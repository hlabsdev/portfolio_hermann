#!/usr/bin/env node
/**
 * Client de publication du blog Portfolio Hermann.
 *
 * Utilise l'API privee documentee dans docs/blog-automation.md.
 * Le jeton BLOG_PUBLISH_TOKEN est lu dans l'environnement, sinon dans le fichier
 * prive ~/.config/portfolio-hermann/blog.env (ligne BLOG_PUBLISH_TOKEN=...,
 * chmod 600, hors du depot). Il n'est jamais affiche.
 *
 * Usage :
 *   node scripts/blog-publish.mjs check
 *   node scripts/blog-publish.mjs list
 *   node scripts/blog-publish.mjs get --slug mon-slug [--out article.md]
 *   node scripts/blog-publish.mjs pull --slug mon-slug | --all   (ecrit content/blog/<slug>/article.md)
 *   node scripts/blog-publish.mjs backup [--dir ~/backups/portfolio-hermann]
 *   node scripts/blog-publish.mjs article --file article.md|article.json [--status draft|scheduled|published] [--dry-run]
 *
 * Format article.md (source versionnee dans content/blog/<slug>/article.md) :
 *   ---
 *   title: Mon titre
 *   slug: mon-slug
 *   summary: Resume de 130 a 160 caracteres.
 *   tags: Elixir, Phoenix
 *   cover_url: /article-media/xxx.webp
 *   status: scheduled
 *   published_at: 2026-12-18T09:00:00Z
 *   ---
 *   Corps en Markdown...
 *   node scripts/blog-publish.mjs media --file cover.webp --alt "Description"
 *   node scripts/blog-publish.mjs delete --slug mon-slug
 *
 * Codes de sortie : 0 succes, 1 erreur API, 2 usage ou configuration.
 */

import { readFileSync, statSync } from "node:fs";
import { mkdir, readFile, readdir, rm, writeFile } from "node:fs/promises";
import { homedir } from "node:os";
import { basename, extname, join } from "node:path";

const BASE_URL = (process.env.BLOG_API_URL || "https://portfolio-hermann.fly.dev").replace(/\/+$/, "");
const TOKEN_FILE =
  process.env.BLOG_TOKEN_FILE || join(homedir(), ".config", "portfolio-hermann", "blog.env");
const TOKEN = process.env.BLOG_PUBLISH_TOKEN || readTokenFile(TOKEN_FILE);
const STATUSES = ["draft", "scheduled", "published"];
const IMAGE_TYPES = {
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".png": "image/png",
  ".gif": "image/gif",
  ".webp": "image/webp",
};

// Lit BLOG_PUBLISH_TOKEN=... dans un fichier prive. Refuse un fichier lisible
// par d'autres utilisateurs (permissions attendues : 600).
function readTokenFile(path) {
  let content;
  try {
    if (process.platform !== "win32" && (statSync(path).mode & 0o077) !== 0) {
      console.error("ATTENTION: " + path + " est lisible par d'autres utilisateurs ; executez chmod 600 dessus.");
      return "";
    }
    content = readFileSync(path, "utf8");
  } catch {
    return "";
  }
  const line = content.split(/\r?\n/).find((l) => /^\s*(export\s+)?BLOG_PUBLISH_TOKEN\s*=/.test(l));
  if (!line) return "";
  return line.replace(/^\s*(export\s+)?BLOG_PUBLISH_TOKEN\s*=\s*/, "").trim().replace(/^["']|["']$/g, "");
}

function fail(message, code = 1) {
  console.error("ERREUR: " + message);
  process.exit(code);
}

function parseArgs(argv) {
  const [command, ...rest] = argv;
  const options = {};
  for (let i = 0; i < rest.length; i += 1) {
    const arg = rest[i];
    if (!arg.startsWith("--")) fail("argument inattendu: " + arg, 2);
    const key = arg.slice(2);
    if (key === "dry-run" || key === "all" || key === "force") {
      options[key] = true;
    } else {
      const value = rest[i + 1];
      if (value === undefined || value.startsWith("--")) fail("valeur manquante pour " + arg, 2);
      options[key] = value;
      i += 1;
    }
  }
  return { command, options };
}

function requireToken() {
  if (!TOKEN) {
    fail(
      "BLOG_PUBLISH_TOKEN introuvable (ni variable d'environnement, ni " + TOKEN_FILE + "). " +
        "Creez ce fichier (chmod 600) avec la ligne BLOG_PUBLISH_TOKEN=<jeton>, sans jamais le mettre dans le depot.",
      2,
    );
  }
}

async function api(path, init = {}) {
  const headers = { ...(init.headers || {}), Authorization: "Bearer " + TOKEN };
  let response;
  try {
    response = await fetch(BASE_URL + path, { ...init, headers });
  } catch (error) {
    fail("reseau injoignable (" + BASE_URL + path + "): " + error.message);
  }
  const raw = await response.text();
  let payload = null;
  try {
    payload = raw ? JSON.parse(raw) : null;
  } catch {
    payload = null;
  }
  return { status: response.status, payload, raw };
}

function apiError(result, context) {
  const code = (result.payload && result.payload.error && result.payload.error.code) || "unknown";
  const message =
    (result.payload && result.payload.error && result.payload.error.message) || result.raw.slice(0, 300);
  const hints = {
    not_configured: "BLOG_PUBLISH_TOKEN n'est pas configure sur Fly.io (503).",
    unauthorized:
      "Jeton refuse (401): le secret Fly et le coffre de la tache divergent ou le jeton a ete revoque.",
  };
  fail(context + ": HTTP " + result.status + " [" + code + "] " + message + (hints[code] ? "\n" + hints[code] : ""));
}

function validateArticle(article) {
  const problems = [];
  if (!article.title || String(article.title).trim() === "") problems.push("title est obligatoire");
  if (!article.body_markdown || String(article.body_markdown).trim().length < 500) {
    problems.push("body_markdown est obligatoire et doit contenir un vrai article (>= 500 caracteres)");
  }
  if (article.status !== undefined && !STATUSES.includes(article.status)) {
    problems.push("status doit valoir " + STATUSES.join(", "));
  }
  if (article.status === "scheduled") {
    if (!article.published_at) {
      problems.push("published_at est obligatoire pour une publication programmee");
    } else {
      const when = new Date(article.published_at);
      if (Number.isNaN(when.getTime())) problems.push("published_at doit etre une date ISO 8601 valide");
      else if (when.getTime() <= Date.now()) problems.push("published_at doit etre dans le futur");
    }
  }
  if (article.body_markdown && /\[À CONFIRMER/i.test(article.body_markdown) && article.status !== "draft") {
    problems.push("il reste des marqueurs [À CONFIRMER ...] : envoyer en draft tant qu'ils ne sont pas resolus");
  }
  if (article.summary && (article.summary.length < 130 || article.summary.length > 160)) {
    console.error("ATTENTION: summary fait " + article.summary.length + " caracteres (130 a 160 attendus pour la meta description).");
  }
  if (article.body_markdown && /<[a-z][\s\S]*>/i.test(article.body_markdown)) {
    problems.push("le HTML brut n'est pas rendu: utilisez uniquement du Markdown");
  }
  if (article.cover_url && !String(article.cover_url).startsWith("/article-media/")) {
    problems.push("cover_url doit provenir de l'endpoint media (/article-media/...)");
  }
  return problems;
}

async function commandCheck() {
  requireToken();
  const result = await api("/api/articles");
  if (result.status === 200 && result.payload && result.payload.ok === true) {
    console.log("OK: API joignable sur " + BASE_URL + " et jeton accepte (" + result.payload.count + " articles).");
    return;
  }
  // Serveur pas encore mis a jour (sans GET /api/articles) : ancienne verification.
  if (result.status === 404 || result.status === 405) {
    const legacy = await api("/api/articles", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ title: "", body_markdown: "" }),
    });
    if (legacy.status === 400 || legacy.status === 422) {
      console.log("OK: API joignable sur " + BASE_URL + " et jeton accepte (serveur sans GET /api/articles : deployer la derniere version).");
      return;
    }
    apiError(legacy, "Verification du jeton");
  }
  apiError(result, "Verification du jeton");
}

async function commandList() {
  requireToken();
  const result = await api("/api/articles");
  if (result.status !== 200 || !result.payload || result.payload.ok !== true) apiError(result, "Liste");
  console.log("OK: " + result.payload.count + " articles");
  for (const a of result.payload.articles) {
    const date = a.published_at ? a.published_at.slice(0, 10) : "----------";
    console.log(
      [a.status.padEnd(9), date, String(a.word_count || 0).padStart(5) + " mots", a.slug, "|", a.title].join("  "),
    );
  }
}

async function commandGet(options) {
  requireToken();
  if (!options.slug) fail("--slug est obligatoire", 2);
  const result = await api("/api/articles/" + encodeURIComponent(options.slug));
  if (result.status !== 200 || !result.payload || result.payload.ok !== true) apiError(result, "Lecture");
  const a = result.payload.article;
  console.log("OK: article " + JSON.stringify(a.title));
  console.log("  statut   : " + a.status + (a.published_at ? " (" + a.published_at + ")" : ""));
  console.log("  mots     : " + a.word_count);
  console.log("  public   : " + a.public_url);
  console.log("  apercu   : " + a.preview_url);
  if (options.out) {
    await writeFile(options.out, a.body_markdown, "utf8");
    console.log("  markdown : " + options.out);
  } else {
    console.log("\n" + a.body_markdown);
  }
}

// En-tete "cle: valeur" entre deux lignes "---", puis le corps Markdown.
export function parseMarkdownArticle(text) {
  const match = text.replace(/^\uFEFF/, "").match(/^---\r?\n([\s\S]*?)\r?\n---\r?\n?([\s\S]*)$/);
  if (!match) throw new Error("en-tete manquant : le fichier doit commencer par une ligne ---");
  const article = {};
  for (const line of match[1].split(/\r?\n/)) {
    if (line.trim() === "" || line.trim().startsWith("#")) continue;
    const kv = line.match(/^([a-z_]+)\s*:\s*(.*)$/);
    if (!kv) throw new Error("ligne d'en-tete invalide : " + line);
    let value = kv[2].trim().replace(/^"(.*)"$/, "$1");
    if (kv[1] === "tags") {
      value = value.replace(/^\[|\]$/g, "").split(",").map((t) => t.trim().replace(/^"(.*)"$/, "$1")).filter(Boolean);
    }
    if (value !== "") article[kv[1]] = value;
  }
  article.body_markdown = match[2].trim() + "\n";
  return article;
}

async function commandArticle(options) {
  if (!options.file) fail("--file est obligatoire (article.md ou article.json)", 2);
  let article;
  try {
    const raw = await readFile(options.file, "utf8");
    article = options.file.endsWith(".md") ? parseMarkdownArticle(raw) : JSON.parse(raw);
  } catch (error) {
    fail("lecture de l'article impossible (" + options.file + "): " + error.message, 2);
  }
  if (options.status) article.status = options.status;
  // Publier immédiatement : ne jamais laisser une ancienne date programmée
  // dans la charge utile, sinon l'article resterait programmé.
  if (article.status === "published") delete article.published_at;
  const problems = validateArticle(article);
  if (problems.length > 0) fail("article invalide:\n- " + problems.join("\n- "), 2);

  if (options["dry-run"]) {
    console.log(
      "DRY RUN: " + (article.status || "draft") + " / slug " + (article.slug || "(derive du titre)") + " / " +
        article.body_markdown.length + " caracteres",
    );
    return;
  }

  requireToken();
  const result = await api("/api/articles", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(article),
  });
  if (result.status !== 200 || !result.payload || result.payload.ok !== true) apiError(result, "Publication");

  const saved = result.payload.article;
  console.log("OK: article " + JSON.stringify(saved.title) + " enregistre.");
  console.log("  slug     : " + saved.slug);
  const published = saved.published_at ? " (publie le " + saved.published_at + ")" : "";
  console.log("  statut   : " + saved.status + published);
  console.log("  public   : " + (saved.public_url || BASE_URL + "/blog/" + saved.slug));
  if (saved.preview_url && saved.status !== "published") console.log("  apercu   : " + saved.preview_url);
  console.log("  admin    : " + BASE_URL + "/admin/articles");
}

async function commandMedia(options) {
  requireToken();
  if (!options.file) fail("--file est obligatoire (image)", 2);
  const extension = extname(options.file).toLowerCase();
  const type = IMAGE_TYPES[extension];
  if (!type) fail("format non accepte (" + (extension || "sans extension") + "): JPEG, PNG, GIF ou WebP", 2);

  let bytes;
  try {
    bytes = await readFile(options.file);
  } catch (error) {
    fail("lecture de l'image impossible: " + error.message, 2);
  }
  if (bytes.byteLength > 8000000) fail("image trop lourde: 8 Mo maximum", 2);

  const form = new FormData();
  form.append("file", new Blob([bytes], { type }), basename(options.file));
  form.append("alt", options.alt || "");

  const result = await api("/api/articles/media", { method: "POST", body: form });
  if (result.status !== 200 || !result.payload || result.payload.ok !== true) apiError(result, "Televersement");

  console.log("OK: image " + basename(options.file) + " (" + Math.round(bytes.byteLength / 1024) + " Ko)");
  console.log("  url      : " + result.payload.url);
  console.log("  markdown : " + result.payload.markdown);
}

async function commandDelete(options) {
  requireToken();
  if (!options.slug) fail("--slug est obligatoire", 2);
  const result = await api("/api/articles/" + encodeURIComponent(options.slug), { method: "DELETE" });
  if (result.status !== 200 || !result.payload || result.payload.ok !== true) apiError(result, "Suppression");
  console.log("OK: article supprime (" + result.payload.deleted + ").");
}

// Rapatrie un article publie (ou tous) dans content/blog/<slug>/article.md,
// au format attendu par la commande article. N'ecrase pas un fichier existant
// sans --force.
export function toMarkdownArticle(a) {
  const header = [
    "---",
    "title: " + a.title,
    "slug: " + a.slug,
    "summary: " + (a.summary || ""),
    "tags: " + (a.tags || []).join(", "),
    a.cover_url ? "cover_url: " + a.cover_url : null,
    "status: " + a.status,
    a.published_at ? "published_at: " + a.published_at : null,
    "---",
    "",
  ].filter((line) => line !== null);
  return header.join("\n") + a.body_markdown.trim() + "\n";
}

async function commandPull(options) {
  requireToken();
  let slugs;
  if (options.all) {
    const result = await api("/api/articles");
    if (result.status !== 200 || !result.payload || result.payload.ok !== true) apiError(result, "Liste");
    slugs = result.payload.articles.map((a) => a.slug);
  } else if (options.slug) {
    slugs = [options.slug];
  } else {
    fail("--slug <slug> ou --all est obligatoire", 2);
  }
  for (const slug of slugs) {
    const result = await api("/api/articles/" + encodeURIComponent(slug));
    if (result.status !== 200 || !result.payload || result.payload.ok !== true) apiError(result, "Lecture " + slug);
    const dir = join("content", "blog", slug);
    const file = join(dir, "article.md");
    await mkdir(dir, { recursive: true });
    try {
      await writeFile(file, toMarkdownArticle(result.payload.article), { flag: options.force ? "w" : "wx" });
      console.log("OK: " + file);
    } catch (error) {
      if (error.code !== "EEXIST") throw error;
      console.log("IGNORE: " + file + " existe deja (--force pour ecraser)");
    }
  }
}

// Sauvegarde hors site du volume Fly (JSON + images) via GET /api/export.
// Conserve les 12 archives les plus recentes.
async function commandBackup(options) {
  requireToken();
  const dir = (options.dir || join(homedir(), "backups", "portfolio-hermann")).replace(/^~(?=\/|$)/, homedir());
  let response;
  try {
    response = await fetch(BASE_URL + "/api/export", { headers: { Authorization: "Bearer " + TOKEN } });
  } catch (error) {
    fail("reseau injoignable (" + BASE_URL + "/api/export): " + error.message);
  }
  if (response.status !== 200) {
    const raw = await response.text();
    let payload = null;
    try {
      payload = JSON.parse(raw);
    } catch {
      payload = null;
    }
    apiError({ status: response.status, payload, raw }, "Sauvegarde");
  }
  const bytes = Buffer.from(await response.arrayBuffer());
  if (bytes.byteLength < 100) fail("archive vide ou tronquee (" + bytes.byteLength + " octets)");
  await mkdir(dir, { recursive: true });
  const name = "portfolio-data-" + new Date().toISOString().slice(0, 10) + ".tar.gz";
  await writeFile(join(dir, name), bytes, { mode: 0o600 });
  const archives = (await readdir(dir)).filter((f) => /^portfolio-data-.*\.tar\.gz$/.test(f)).sort();
  for (const old of archives.slice(0, Math.max(0, archives.length - 12))) await rm(join(dir, old));
  console.log("OK: sauvegarde " + join(dir, name) + " (" + Math.round(bytes.byteLength / 1024) + " Ko, " +
    (response.headers.get("x-export-files") || "?") + " fichiers)");
}

const isMain = import.meta.url === "file://" + process.argv[1] || process.argv[1]?.endsWith("blog-publish.mjs");
const { command, options } = isMain ? parseArgs(process.argv.slice(2)) : { command: null, options: {} };
switch (isMain ? command : "__import__") {
  case "__import__":
    break;
  case "check":
    await commandCheck();
    break;
  case "list":
    await commandList();
    break;
  case "get":
    await commandGet(options);
    break;
  case "pull":
    await commandPull(options);
    break;
  case "backup":
    await commandBackup(options);
    break;
  case "article":
    await commandArticle(options);
    break;
  case "media":
    await commandMedia(options);
    break;
  case "delete":
    await commandDelete(options);
    break;
  default:
    fail("commandes: check | list | get | pull | backup | article | media | delete", 2);
}
