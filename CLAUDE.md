# Portfolio Hermann GOLO — instructions pour Claude

Portfolio Elixir/Phoenix LiveView déployé sur Fly.io
(https://portfolio-hermann.fly.dev), avec un blog Markdown sur `/blog`, une API
privée de publication et des tâches planifiées qui rédigent, relisent et
vérifient les articles.

Ce fichier est un index : les règles vivent dans les documents ci-dessous, une
seule fois chacune.

## Documents de référence

| Document | Contenu |
| --- | --- |
| [docs/blog-automation-task.md](docs/blog-automation-task.md) | **procédure** : tâches, worktree, étapes, PR, erreurs |
| [docs/blog-style.md](docs/blog-style.md) | **style** : voix, vécu, structure, tics interdits, grille de relecture, social |
| [docs/blog-automation.md](docs/blog-automation.md) | API : endpoints, aperçu privé, médias, export, codes d'erreur |
| [docs/blog-topics.md](docs/blog-topics.md) | banque de sujets, ordre de publication, notes de veille |
| [docs/blog-facts/](docs/blog-facts/) | notes de vécu remplies par Hermann, seule source du vécu |
| [docs/blog-published.md](docs/blog-published.md) | registre lisible des articles (la source de vérité est l'API) |
| [docs/tasks/](docs/tasks/) | prompts des quatre tâches planifiées |

## Tâches planifiées (app Claude, heure Africa/Lome = UTC)

| Tâche | Cron | Prompt |
| --- | --- | --- |
| Rédaction | `0 9 1,11,21 * *` | [docs/tasks/redaction.md](docs/tasks/redaction.md) |
| Relecture J+5 | `0 9 6,16,26 * *` | [docs/tasks/relecture.md](docs/tasks/relecture.md) |
| Jour de publication | `0 10 8,18,28 * *` | [docs/tasks/jour-publication.md](docs/tasks/jour-publication.md) |
| Maintenance | `0 9 3 * *` | [docs/tasks/maintenance.md](docs/tasks/maintenance.md) |

Les tâches travaillent dans le worktree `../portfolio_hermann-blog`, jamais dans
le checkout principal. Sans l'app Claude, les wrappers
`scripts/run-blog-task.sh` / `.ps1` lancent la rédaction en mode headless.

## Développement

```sh
mix setup && mix phx.server   # http://localhost:4000
mix test
```

Sans Elixir local, la suite tourne dans l'image de build :
`docker run --rm -v "$PWD":/app -w /app -e MIX_ENV=test <image elixir + git> mix test`.

## Règles qui s'appliquent à tout travail dans ce dépôt

* Le jeton `BLOG_PUBLISH_TOKEN` ne doit jamais apparaître dans le dépôt, un
  article, une PR ou un journal. Il est lu dans l'environnement ou dans
  `~/.config/portfolio-hermann/blog.env`.
* Données clients confidentielles : voir la section 9 du guide de style.
* Ne jamais supprimer un article publié ni changer son slug.
* Rendu GFM : le HTML brut d'un article est neutralisé ; utiliser le Markdown.
