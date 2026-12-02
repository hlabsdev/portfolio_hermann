# Portfolio Hermann GOLO

Portfolio Elixir/Phoenix LiveView déployé sur Fly.io ([portfolio-hermann.fly.dev](https://portfolio-hermann.fly.dev)).
Après connexion à `/login`, les projets se gèrent dans `/admin/projects`, le parcours dans
`/admin/experiences`, les articles dans `/admin/articles` et les statistiques dans `/admin/stats`.

## Stack technique (v1.0.0)

| Composant | Version stable |
| --- | --- |
| Elixir / Erlang OTP | 1.20.5 / OTP 29.1.2 |
| Phoenix | 1.8.17 |
| Phoenix LiveView | 1.2.15 |
| Bandit | 1.15.0 |
| Phoenix LiveDashboard | 0.9.1 |
| MDEx (Markdown vers HTML) | 0.14.7 |
| Tailwind CSS / esbuild | 3.4.19 / 0.28.2 |

Les dépendances sont verrouillées dans `mix.lock` ; l'image de production est construite par
le `Dockerfile` (Debian bookworm, Elixir 1.20.5, OTP 29.1.2).

## Développement local

Prérequis : Elixir 1.20+ avec Erlang/OTP 29.

```sh
mix setup          # dépendances + assets
mix phx.server     # http://localhost:4000
mix test           # suite ExUnit (inclut les tests Markdown et publication)
```

Le port d'écoute peut être surchargé avec `PORT` (utile si 4000 est réservé sur Windows) :

```sh
PORT=4300 mix phx.server
```

## Contenu et administration

### Articles

Les articles sont rédigés en Markdown depuis `/admin/articles` et conservés sur le volume
persistant Fly (`/data/articles.json`). Trois statuts explicites sont proposés dans l'éditeur :

* **Brouillon** : jamais visible publiquement ;
* **Programmé** : visible à partir de la date/heure UTC choisie (champ « Publication programmée ») ;
* **Publié (maintenant)** : publication immédiate.

Un article programmé peut être publié tout de suite de deux façons :

* dans la liste de `/admin/articles`, bouton **« Publier maintenant »** ;
* via l'API de publication, en renvoyant l'article avec `status: "published"` sans `published_at`
  (voir [la documentation de l'API](docs/blog-automation.md)).

Éditer un article déjà publié conserve sa date de publication d'origine.

### Rendu Markdown

`PortfolioHermannWeb.Helpers.md_to_html/1` centralise le rendu MDEx avec les extensions
GitHub Flavored Markdown : tableaux, listes ordonnées et non ordonnées, listes de tâches,
texte barré, citations, encadrés `[!NOTE]`, blocs de code avec langue, liens automatiques,
notes de bas de page, images et emoji. Le HTML brut présent dans un article est ignoré
(jamais exécuté). Les styles sont fournis par le plugin `@tailwindcss/typography` et des
compléments dans `assets/css/app.css` (tableaux scrollables sur mobile, cases à cocher,
citations, mode sombre).

### Persistance Fly.io

Les données modifiables (projets, compteurs, parcours, articles et images téléversées) sont stockées
dans `PORTFOLIO_DATA_DIR`. En production, `fly.toml` monte le volume
`portfolio_data` dans `/data`. Créer ce volume dans la région `cdg` avant le
premier déploiement :

```sh
fly volumes create portfolio_data --region cdg --size 1 --app portfolio-hermann
```

Le volume Fly est attaché à une seule machine/région. Il survit aux déploiements,
mais ne remplace pas une sauvegarde hors site. Sauvegarder régulièrement
`/data/projects.json`, `/data/techs.json`, `/data/experiences.json`,
`/data/articles.json`, `/data/analytics.json` et
`/data/uploads`. Avec plusieurs machines, migrer le stockage vers PostgreSQL
et un stockage objet tel que S3.

## Optimisations

* Lectures JSON mises en cache (`:persistent_term`) avec invalidation par `mtime`/taille/inode et
  écriture traversante : plus de lecture/décodage à chaque requête.
* Compteurs de vues agrégés en mémoire et écrits par lots (toutes les 5 s, plus un flush à
  l'arrêt propre) au lieu d'une écriture disque par page vue ; statistiques limitées à 365 jours.
* Assets statiques gzippés servis directement depuis les `.gz` produits par `mix phx.digest`.
* Images inutilisées retirées/compressées, composants morts supprimés.

## Déploiement

```sh
fly deploy --app portfolio-hermann
```

Le build Docker exécute `mix deps.get`, `mix assets.deploy` (Tailwind + esbuild + digest) et
`mix release`. Les secrets requis sont `SECRET_KEY_BASE`, `ADMIN_PASSWORD` et
`BLOG_PUBLISH_TOKEN` ; `FORMSUBMIT_ALIAS` est facultatif (`fly secrets list`).

## Automatisation du blog

Quatre tâches planifiées de l'app Claude rédigent, relisent, vérifient et
entretiennent le blog (trois articles par mois, publiés les 8, 18 et 28). Point
d'entrée : [CLAUDE.md](CLAUDE.md) ; procédure : [mode opératoire](docs/blog-automation-task.md) ;
style : [guide de style](docs/blog-style.md).

* Chaque article est versionné dans `content/blog/<slug>/article.md` et relu dans
  une PR vers `develop` avant sa date de publication.
* Le vécu raconté vient uniquement des [notes de vécu](docs/blog-facts/) remplies par Hermann.
* Le rendu se vérifie avec un lien d'**aperçu privé** signé (14 jours, `noindex`),
  donné par l'API et par le bouton « Aperçu privé » de `/admin/articles`.
* Le jeton de publication est lu dans l'environnement ou dans
  `~/.config/portfolio-hermann/blog.env` (permissions 600, hors du dépôt).
* Client : `node scripts/blog-publish.mjs check | list | get | pull | article | media | backup | delete`.

## Référencement

Chaque article expose sa description, ses balises Open Graph / Twitter, un lien
canonique et un JSON-LD `BlogPosting`. Le site publie `/sitemap.xml` et le flux
RSS `/blog/feed.xml` (articles publiés uniquement) ; `robots.txt` pointe vers le sitemap.

## Sauvegardes

`node scripts/blog-publish.mjs backup` télécharge une archive `.tar.gz` du volume
(`GET /api/export` : JSON et images) dans `~/backups/portfolio-hermann/` et garde les
12 plus récentes. La tâche de maintenance la lance chaque mois.

## Sécurité

* Connexion admin : `ADMIN_PASSWORD` obligatoire, comparaison en temps constant,
  blocage 15 min après 5 échecs par IP (`fly-client-ip`).
* Paramètres envoyés par le navigateur convertis par liste blanche, jamais par
  `String.to_atom/1`.

## Formulaire de contact

Les messages passent par FormSubmit. Après la première confirmation, FormSubmit
envoie un alias aléatoire : le définir avec
`fly secrets set FORMSUBMIT_ALIAS=<alias> --app portfolio-hermann` pour ne plus
exposer l'adresse Gmail dans le HTML. Sans alias, l'adresse sert de repli.

## Learn more

* Official website: <https://www.phoenixframework.org/>
* Guides: <https://hexdocs.pm/phoenix/overview.html>
* Docs: <https://hexdocs.pm/phoenix>
* Forum: <https://elixirforum.com/c/phoenix-forum>
