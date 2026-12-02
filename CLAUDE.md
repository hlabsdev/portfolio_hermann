# Portfolio Hermann GOLO — instructions pour Claude

Ce dépôt contient un portfolio Elixir/Phoenix LiveView déployé sur Fly.io
(https://portfolio-hermann.fly.dev), avec un blog Markdown servi sur `/blog` et une API
privée de publication. Ce fichier est le point d'entrée pour Claude Code : il résume le
contexte et renvoie vers les documents de référence.

## Tâche récurrente : publier un article de blog

Cadence prévue : trois articles par mois, les **1er, 11 et 21 à 09:00 (Africa/Lome)**.
Chaque article est envoyé à l'API avec `status: "scheduled"` et `published_at` fixé à
**J+7 à 09:00 UTC**, ce qui laisse une semaine de relecture avant la mise en ligne.

Le prompt complet à exécuter est dans [docs/claude-task.md](docs/claude-task.md). Le mode
opératoire de référence reste [docs/blog-automation-task.md](docs/blog-automation-task.md).

## À lire avant d'agir

| Document | Contenu |
| --- | --- |
| [docs/blog-automation.md](docs/blog-automation.md) | API, authentification, médias, codes d'erreur |
| [docs/blog-automation-task.md](docs/blog-automation-task.md) | étapes, garde-fous, erreurs, règles éditoriales |
| [docs/blog-topics.md](docs/blog-topics.md) | banque de sujets, ordre de publication, notes de veille |
| [docs/blog-published.md](docs/blog-published.md) | registre des slugs déjà utilisés |
| [docs/social/](docs/social/) | format des versions X et LinkedIn |
| [docs/claude-prompt.md](docs/claude-prompt.md) | installation, vérification, planification |

## Prérequis et vérification

- `BLOG_PUBLISH_TOKEN` doit être défini dans l'environnement de la tâche, avec la même
  valeur que le secret Fly. Il ne doit jamais apparaître dans le dépôt, un article, un
  fichier social ou un journal.
- Node.js et Python/Pillow sont nécessaires (le dépôt contient `scripts/blog-publish.mjs`
  et `scripts/blog_images.py`).
- Avant toute rédaction : `node scripts/blog-publish.mjs check` doit afficher `OK`.
  Un `503 not_configured` ou un `401 unauthorized` impose l'arrêt et un rapport, sans
  rien rédiger ni publier.

## Commandes utiles

```sh
node scripts/blog-publish.mjs check
node scripts/blog-publish.mjs media --file tmp/blog/<slug>/cover.webp --alt "Description"
node scripts/blog-publish.mjs article --file tmp/blog/<slug>/article.json --dry-run
node scripts/blog-publish.mjs article --file tmp/blog/<slug>/article.json
node scripts/blog-publish.mjs article --file tmp/blog/<slug>/article.json --status published
```

La publication n'est réussie que si la sortie contient `OK: article`. Le même slug met à
jour l'article existant : ne jamais changer le slug d'un article publié.

## Rendu et vérification

Le rendu est du **GitHub Flavored Markdown** : tableaux GFM, listes, liens, blocs de code
avec langue, citations, encadrés `[!NOTE]`, images, notes de bas de page. Le HTML brut est
interdit (il est neutralisé par le site). Pour plusieurs colonnes, préférer un tableau à
une longue liste.

Un article `scheduled` est **invisible publiquement** jusqu'à sa date. Pour vérifier le
rendu avant cette date, publier temporairement l'article (`status: "published"`, sans
`published_at`), contrôler la page publique, puis le reprogrammer immédiatement avec le
même slug et la date future. Cette opération expose l'article quelques secondes : la faire
d'une traite et toujours reprogrammer, même en cas d'erreur.

Contrôles attendus sur la page publique : HTTP 200, tableaux `<table>` si l'article en
contient, listes et liens rendus, images accessibles, aucun paragraphe commençant par un
tube (`|`).

## Règles éditoriales

- Article inédit en français, 1 200 à 1 800 mots, ton retour d'expérience, 5 à 8 sections H2.
- Anonymiser les clients et retirer tout chiffre interne : jamais OIF, Sanlam Allianz,
  Assemblée nationale du Togo, ni de données de clients microfinance.
- Citer chaque source externe par un lien (sources 2025-2026 prioritaires) ; ne rien inventer.
- Images originales générées avec Python/Pillow (fond slate très foncé, accent orange,
  WebP) ; jamais de fausse capture d'écran ni de donnée client identifiable.
- Ne jamais supprimer un article existant ni réutiliser un slug du registre.
- Ne pas boucler sur une erreur : appliquer le tableau des erreurs et signaler le blocage.

## Planification

Le prompt récurrent peut être exécuté par un planificateur. Les wrappers
[scripts/run-blog-task.sh](scripts/run-blog-task.sh) (macOS/Linux) et
[scripts/run-blog-task.ps1](scripts/run-blog-task.ps1) (Windows) lisent
`docs/claude-task.md`, vérifient la présence du CLI `claude` et du jeton, puis lancent
Claude en mode headless.

Par défaut, ils passent `--permission-mode acceptEdits` pour que Claude puisse écrire les
fichiers. Pour une exécution totalement non interactive, autoriser explicitement les
outils nécessaires avec la variable `CLAUDE_EXTRA_ARGS` (par exemple
`--allowedTools "Bash,Edit,Write,Read,WebFetch,WebSearch"`), ou choisir un autre mode via
`CLAUDE_PERMISSION_MODE`. N'utiliser `bypassPermissions` que dans un environnement isolé.
Sans autorisation adaptée, Claude peut rester bloqué sur une demande de permission.

```sh
# macOS / Linux (cron, 1er, 11 et 21 à 09:00)
0 9 1,11,21 * * /chemin/portfolio_hermann/scripts/run-blog-task.sh
```

```bat
REM Windows (Planificateur de tâches, 1er, 11 et 21 à 09:00)
schtasks /Create /SC MONTHLY /D 1,11,21 /ST 09:00 /TN "Blog portfolio Hermann" /TR "pwsh -NoProfile -File C:\work\portfolio_hermann\scripts\run-blog-task.ps1"
```

Après chaque exécution, vérifier le rapport produit : titre, slug, URL, date programmée,
statut, sources et chemins des versions sociales.
