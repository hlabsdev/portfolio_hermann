# Automatisation du blog — guide Claude

Le dépôt est prêt à être confié à Claude Code. Le contexte général est dans
[CLAUDE.md](../CLAUDE.md) ; le prompt de la tâche récurrente est maintenu dans
[docs/claude-task.md](claude-task.md) et le mode opératoire de référence dans
[docs/blog-automation-task.md](blog-automation-task.md).

## Prérequis

1. Le secret Fly `BLOG_PUBLISH_TOKEN` est configuré :
   `fly secrets set BLOG_PUBLISH_TOKEN=<jeton> --app portfolio-hermann`.
2. Exactement le même jeton est disponible dans l'environnement de la machine qui
   exécute la tâche (profil utilisateur, gestionnaire de secrets, coffre de l'outil).
   Jamais dans un fichier du dépôt, un article ou un journal.
3. L'API répond :

```sh
node scripts/blog-publish.mjs check
```

La sortie doit contenir `OK`. Un `503 not_configured` signifie que le secret Fly
manque ; un `401 unauthorized` que le jeton de la tâche diffère du secret Fly. Dans les
deux cas : arrêter, ne rien publier, signaler.

## Vérification avant rédaction

```sh
node scripts/blog-publish.mjs check
node scripts/blog-publish.mjs article --file tmp/blog/<slug>/article.json --dry-run
```

Le mode `--dry-run` valide le JSON (titre, corps, statut, date future, absence de HTML
brut) sans appel réseau. Un article programmé est invisible jusqu'à sa date ; pour
contrôler le rendu public avant cette date, publier temporairement puis reprogrammer :
voir la section « Rendu et vérification » de [CLAUDE.md](../CLAUDE.md).

## Planification

Avec le jeton fourni par l'environnement du planificateur, jamais par un fichier du
dépôt. Deux wrappers lisent `docs/claude-task.md`, vérifient la présence du CLI `claude`
et du jeton, puis lancent Claude en mode headless :

```sh
# macOS / Linux (cron, les 1er, 11 et 21 à 09:00)
0 9 1,11,21 * * /chemin/portfolio_hermann/scripts/run-blog-task.sh
```

```bat
REM Windows (Planificateur de tâches, les 1er, 11 et 21 à 09:00)
schtasks /Create /SC MONTHLY /D 1,11,21 /ST 09:00 /TN "Blog portfolio Hermann" /TR "pwsh -NoProfile -File C:\work\portfolio_hermann\scripts\run-blog-task.ps1"
```

Le jeton doit être défini dans l'environnement du planificateur (coffre de secrets,
profil utilisateur). Un jeton absent fait échouer le wrapper avec le code 2, sans rien
publier ; un CLI `claude` absent échoue avec le code 127.

Les wrappers passent `--permission-mode acceptEdits` par défaut. Pour une exécution
totalement non interactive, ajouter les autorisations nécessaires via `CLAUDE_EXTRA_ARGS`
(par exemple `--allowedTools "Bash,Edit,Write,Read,WebFetch,WebSearch"`) ou adapter
`CLAUDE_PERMISSION_MODE`. Réserver `bypassPermissions` aux environnements isolés.

## Déclenchement manuel

```sh
node scripts/blog-publish.mjs check
node scripts/blog-publish.mjs article --file tmp/blog/<slug>/article.json --dry-run
node scripts/blog-publish.mjs article --file tmp/blog/<slug>/article.json --status published
```

La dernière commande publie immédiatement ; pour une publication programmée, laisser
`status: "scheduled"` et une date future dans le JSON.

## Ce qui est déjà en place

- `scripts/blog-publish.mjs` : client Node sans dépendance (`check`, `article`,
  `media`, `delete`), lecture de `BLOG_PUBLISH_TOKEN` dans l'environnement ;
- `scripts/blog_images.py` : primitives Python/Pillow pour les couvertures et figures ;
- `scripts/run-blog-task.ps1` et `scripts/run-blog-task.sh` : wrappers pour le planificateur ;
- `docs/blog-automation.md`, `docs/blog-automation-task.md`, `docs/blog-topics.md`,
  `docs/blog-published.md`, `docs/social/` : documentation et registres ;
- l'API privée Phoenix (jeton bearer, 503/401 explicites, publication programmée,
  téléversement d'images) et le rendu GFM testé par `test/portfolio_hermann_web/markdown_test.exs`.

Pour faire évoluer la tâche, modifier `docs/blog-automation-task.md` et
`docs/claude-task.md` : un planificateur qui lit le fichier de prompt n'a pas besoin
d'être recréé.
