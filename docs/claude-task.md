# Tâche récurrente — publier un article du blog

Prompt à exécuter par un planificateur (Claude Code en mode headless, cron ou
Planificateur de tâches Windows). Il s'appuie sur `CLAUDE.md` à la racine et sur les
documents de référence du dossier `docs/`.

## Contexte

Dépôt du portfolio Elixir/Phoenix LiveView de Hermann GOLO, déployé sur
https://portfolio-hermann.fly.dev. Le blog Markdown est servi sur `/blog` et une API privée
permet de créer, programmer et illustrer les articles.

Cadence : **1er, 11 et 21 de chaque mois à 09:00 (Africa/Lome)**. Chaque article est
programmé à **J+7 à 09:00 UTC** pour laisser une semaine de relecture.

Documents à lire avant d'agir :

- `docs/blog-automation.md` — API de publication, médias, erreurs ;
- `docs/blog-automation-task.md` — mode opératoire de référence ;
- `docs/blog-topics.md` — banque de sujets et ordre de publication ;
- `docs/blog-published.md` — registre des slugs déjà utilisés.

## Déroulement

1. **Vérifier l'accès.** Charger l'environnement de travail (Node, Python), puis exécuter
   `node scripts/blog-publish.mjs check`.
   - Si la sortie contient `HTTP 503 [not_configured]` ou `HTTP 401 [unauthorized]`, ou si
     le script signale que `BLOG_PUBLISH_TOKEN` est absent : ne rien rédiger, ne rien
     publier, et terminer par un rapport indiquant que le secret doit être configuré côté
     Fly et côté coffre de secrets de la tâche.

2. **Éviter les doublons.** Comparer `docs/blog-published.md` et la page publique
   https://portfolio-hermann.fly.dev/blog : aucun slug ni sujet déjà traité ne doit être
   repris.

3. **Choisir le sujet.** Prendre le premier sujet marqué `a traiter` dans
   `docs/blog-topics.md`, en suivant l'ordre de publication conseillé. Vérifier les faits
   par 2 à 4 recherches en ligne (sources 2025-2026 prioritaires) et rédiger un article
   inédit en français de 1 200 à 1 800 mots, en première personne, avec 5 à 8 sections H2.

4. **Écrire l'article** dans `tmp/blog/<slug>/article.json` avec `title`, `slug` stable en
   kebab-case, `summary`, `tags` (2 à 4), `status`, `published_at` et `body_markdown`.
   Rendu GitHub Flavored Markdown : tableaux GFM, listes, liens, blocs de code avec langue,
   citations, notes de bas de page. HTML brut interdit. Préférer un tableau à une longue
   liste dès qu'il y a plusieurs colonnes.

5. **Illustrer.** Générer au moins une image originale avec Python/Pillow
   (`scripts/blog_images.py` : fond slate très foncé, accent orange, cartes arrondies), en
   WebP, plus une figure dans le corps en plus de la couverture. Jamais de fausse capture
   d'écran ni de donnée client identifiable. Téléverser avec
   `node scripts/blog-publish.mjs media --file <image> --alt "..."`, puis utiliser l'URL
   renvoyée pour `cover_url` et dans le corps.

6. **Publier en programmé.** Envoyer l'article avec `status: "scheduled"` et
   `published_at` = dans 7 jours à 09:00 UTC, via
   `node scripts/blog-publish.mjs article --file tmp/blog/<slug>/article.json`.
   Ne considérer l'envoi réussi que si la sortie contient `OK: article`.

7. **Vérifier le rendu public.** Un article programmé est invisible jusqu'à sa date. Pour
   contrôler le rendu : publier temporairement l'article (`status: "published"`, sans
   `published_at`), vérifier la page publique (HTTP 200, balises `<table>` si l'article en
   contient, listes et liens rendus, images accessibles, aucun paragraphe commençant par
   un tube), puis **reprogrammer immédiatement** le même slug avec la date future. Cette
   publication temporaire doit durer quelques secondes et la reprogrammation doit avoir
   lieu même en cas d'erreur de vérification. Si le rendu est incorrect, corriger le
   Markdown, republier et revérifier avant de reprogrammer.

8. **Journaliser.** Ajouter une ligne dans `docs/blog-published.md` (date d'envoi, titre,
   slug, statut, date de publication, sujet clôturé) et passer le sujet à `traite` dans
   `docs/blog-topics.md`.

9. **Versions sociales.** Écrire `docs/social/<slug>.md` : un post X court (moins de
   280 caractères) avec le lien public, un fil X de 3 posts, et un post LinkedIn de 900 à
   1 300 caractères avec le lien et 3 à 5 enseignements.

## Règles

- Ne jamais afficher, enregistrer ou committer le jeton `BLOG_PUBLISH_TOKEN`.
- Ne pas publier de données clients confidentielles : jamais OIF, Sanlam Allianz,
  Assemblée nationale du Togo, ni de données de clients microfinance.
- Citer chaque source externe par un lien ; ne pas inventer d'URL, de chiffre ou de citation.
- Ne pas boucler sur une erreur : appliquer le tableau des erreurs du mode opératoire.
- Ne jamais supprimer un article existant ; éditer un article publié avec le même slug.
- Un article par exécution, sans changer le slug après publication.

## Rapport final attendu

Titre, slug, URL publique, date de publication programmée, statut obtenu, résumé en trois
phrases, liste des sources vérifiées, résultat des contrôles de rendu (tableaux, listes,
liens), et chemins des versions sociales. Si la tâche s'arrête avant publication, expliquer
précisément le blocage et l'action attendue de Hermann.
