# Mode opératoire du blog automatisé

**Source unique des règles de procédure.** Les prompts des tâches planifiées
(dossier [tasks/](tasks/)) renvoient ici ; pour changer une règle, modifier ce
fichier, pas les prompts. Le style et la grille de relecture sont dans
[blog-style.md](blog-style.md), l'API dans [blog-automation.md](blog-automation.md).

## 1. Vue d'ensemble

Quatre tâches planifiées dans l'app Claude (onglet Code), heure locale
Africa/Lome (= UTC) :

| Tâche | Quand | Fait | Ne fait jamais |
| --- | --- | --- | --- |
| [Rédaction](tasks/redaction.md) | 1er, 11, 21 à 09:00 | rédige, illustre, programme à J+7, ouvre une PR | publier immédiatement |
| [Relecture](tasks/relecture.md) | 6, 16, 26 à 09:00 | relit à froid avec la grille, intègre les commentaires de PR, renvoie l'article | changer le slug ou avancer la date |
| [Jour de publication](tasks/jour-publication.md) | 8, 18, 28 à 10:00 | vérifie la page en ligne, SEO, RSS ; livre les posts sociaux | poster sur les réseaux, fusionner la PR |
| [Maintenance](tasks/maintenance.md) | 3 de chaque mois à 09:00 | sauvegarde, liens morts, veille, banque de sujets, notes de vécu à remplir | supprimer un article |

Les articles sont publiés les 8, 18 et 28. Hermann a donc six jours pour
relire la PR, et la relecture automatique passe deux jours avant la mise en
ligne.

Ce que fait Hermann :

* remplir les [notes de vécu](blog-facts/) des prochains sujets ;
* commenter la PR de l'article (corrections, réponses aux `[À CONFIRMER]`) ;
* fusionner la PR après publication ;
* poster les versions sociales le jour J.

## 2. Prérequis

1. Secret Fly `BLOG_PUBLISH_TOKEN` configuré :
   `fly secrets set BLOG_PUBLISH_TOKEN=<jeton> --app portfolio-hermann`.
2. Le même jeton sur la machine qui exécute les tâches, dans le fichier privé
   `~/.config/portfolio-hermann/blog.env` (permissions 600), sous la forme
   `BLOG_PUBLISH_TOKEN=<jeton>`. La variable d'environnement du même nom, si
   elle existe, est prioritaire. Le jeton n'apparaît jamais dans le dépôt, un
   article, un fichier social, une PR ou un rapport.
3. `gh` authentifié sur le compte propriétaire du dépôt (`gh auth status`).
4. Node.js 18+ et Python 3 avec Pillow.
5. L'app Claude ouverte : une tâche manquée s'exécute à la réouverture.

## 3. Espace de travail Git

Les tâches ne touchent jamais au checkout de travail de Hermann. Elles
utilisent un worktree dédié, à côté du dépôt :

```sh
REPO=/home/hermann/work/ventures/portfolio/portfolio_hermann
WT=/home/hermann/work/ventures/portfolio/portfolio_hermann-blog
git -C "$REPO" fetch origin
[ -d "$WT" ] || git -C "$REPO" worktree add --detach "$WT" origin/develop
cd "$WT"
```

* Une branche par article : `blog/<slug>`, créée depuis `origin/develop`.
* Une PR par article, vers `develop`, titre `Blog : <titre>`.
* La maintenance travaille sur `chore/blog-maintenance-AAAA-MM`.
* Une tâche ne fusionne jamais, ne force jamais un push, ne supprime jamais une
  branche distante.
* Si le worktree a des modifications non commitées d'une exécution précédente,
  ne rien écraser : les signaler dans le rapport et s'arrêter.

## 4. Fichiers d'un article

```
content/blog/<slug>/
  article.md      # en-tête (title, slug, summary, tags, cover_url, status, published_at) + corps
  cover.webp      # couverture générée
  fig-*.webp      # figures du corps
docs/social/<slug>.md
```

`article.md` est la source de vérité relue dans la PR. Toute correction se fait
dans ce fichier, puis il est renvoyé à l'API avec le même slug.

## 5. Commandes

```sh
node scripts/blog-publish.mjs check                       # OK attendu, sinon arrêt
node scripts/blog-publish.mjs list                        # tous les articles, programmés compris
node scripts/blog-publish.mjs get --slug <slug>           # corps, aperçu privé
node scripts/blog-publish.mjs pull --slug <slug> | --all  # source dans content/blog/<slug>/article.md
node scripts/blog-publish.mjs media --file <img> --alt "<texte>"
node scripts/blog-publish.mjs article --file content/blog/<slug>/article.md --dry-run
node scripts/blog-publish.mjs article --file content/blog/<slug>/article.md
node scripts/blog-publish.mjs backup                      # archive du volume Fly
```

Un envoi n'est réussi que si la sortie contient `OK: article`. La sortie donne
l'URL d'**aperçu privé** des brouillons et articles programmés : c'est elle qui
sert à vérifier le rendu. **Ne plus jamais publier temporairement un article
pour le vérifier.**

## 6. Rédaction (détail)

1. **Accès** : `check`. Sur `503 not_configured`, `401 unauthorized` ou jeton
   introuvable : ne rien rédiger, rapport, fin.
2. **Doublons** : `list` est la source de vérité (le registre
   [blog-published.md](blog-published.md) n'en est qu'une copie lisible).
   Aucun slug ni sujet déjà présent. Vérifier aussi qu'aucune PR `blog/*` n'est
   ouverte pour le même sujet (`gh pr list --state open --search "head:blog/"`).
3. **Sujet** : premier sujet `a traiter` dans l'ordre conseillé de
   [blog-topics.md](blog-topics.md). Si l'actualité le rend obsolète, prendre
   le suivant et le noter.
4. **Vécu** : lire `docs/blog-facts/<ID>.md`. Appliquer la section 3 du guide
   de style. Sans notes remplies, pas de scène vécue inventée.
5. **Recherche** : 2 à 4 recherches, sources 2025-2026 prioritaires, relire les
   notes de veille de la banque de sujets.
6. **Écriture** : `content/blog/<slug>/article.md`, selon le guide de style.
   `status: scheduled`, `published_at` = J+7 à `09:00:00Z`.
   S'il reste un `[À CONFIRMER : …]`, mettre `status: draft` : l'article ne
   sera pas publié tant que Hermann n'a pas répondu dans la PR.
7. **Code** : exécuter ou compiler les extraits quand c'est possible.
8. **Illustrations** : `scripts/blog_images.py` (fond slate très foncé, accent
   orange, WebP < 8 Mo), couverture + au moins une figure. Téléverser, reporter
   les URL `/article-media/...` dans l'en-tête et le corps.
9. **Auto-relecture** : appliquer la grille (section 11 du guide de style),
   corriger.
10. **Envoi** : `--dry-run`, puis envoi réel.
11. **Vérification** : ouvrir l'URL d'aperçu privé ; contrôler HTTP 200,
    `<table>` si l'article a des tableaux, listes, liens, images, blocs de code,
    aucun paragraphe commençant par `|`. Corriger et renvoyer si besoin.
12. **Registre et banque** : ligne en tête de `blog-published.md`, sujet passé à
    `traite (<slug>, JJ/MM/AAAA)` dans `blog-topics.md`.
13. **Social** : `docs/social/<slug>.md` (section 10 du guide de style).
14. **PR** : commit sur `blog/<slug>`, push, PR vers `develop` avec le corps
    décrit en section 9.

## 7. Relecture à J+5 (détail)

1. `check`, puis trouver l'article programmé dans les 3 prochains jours
   (`list`) et sa PR ouverte.
2. Lire **tous** les commentaires de la PR (`gh pr view <n> --comments` et
   `gh api repos/{owner}/{repo}/pulls/<n>/comments` pour les commentaires de
   ligne). Les commentaires de Hermann sont des corrections à appliquer, sauf
   s'ils contredisent le guide de confidentialité.
3. Relire `article.md` à froid avec la grille complète. Vérifier chaque lien
   externe (HTTP 200 ou redirection valide).
4. Appliquer les corrections dans `article.md`, commit, push, renvoyer à l'API
   avec **le même slug et la même date**.
5. Si un `[À CONFIRMER]` a reçu une réponse dans la PR : l'intégrer et passer
   en `scheduled` à la date prévue (si elle est encore dans le futur ; sinon
   prochain 8, 18 ou 28 à 09:00 UTC). Sans réponse : laisser en `draft`.
6. Commenter la PR avec la grille notée (OK / corrigé / à confirmer) et l'URL
   d'aperçu privé à jour.

## 8. Jour de publication (détail)

1. `list` : article dont `published_at` est aujourd'hui et `status` publié.
   S'il n'y en a pas (brouillon bloqué), le signaler avec la raison.
2. Page publique : HTTP 200 ; `og:title`, `og:image`, `description`, lien
   canonique et JSON-LD `BlogPosting` présents ; l'article figure dans
   `/sitemap.xml` et `/blog/feed.xml` ; l'image de couverture répond.
3. Rapport : les textes de `docs/social/<slug>.md` prêts à copier, avec l'URL
   publique. Commenter la PR : « Publié, prête à fusionner ».

## 9. Corps de PR d'un article

```markdown
## <titre>

- Publication programmée : <date> 09:00 UTC (statut : scheduled | draft)
- Aperçu privé : <url d'aperçu>
- Sujet : <ID> · Notes de vécu : remplies | absentes
- Mots : <n> · Figures : <n>

### Résumé
<3 phrases>

### À confirmer par Hermann
- [ ] <question> (ou « Rien »)

### Sources vérifiées
- <lien>

### Auto-relecture
<grille notée>
```

## 10. Erreurs

| Réponse | Cause probable | Action |
| --- | --- | --- |
| jeton introuvable / `503 not_configured` | fichier `blog.env` ou secret Fly absent | arrêter, signaler, ne pas réessayer |
| `401 unauthorized` | jeton local différent du secret Fly | arrêter, demander la rotation |
| `409 slug_taken` | slug pris par un autre article | changer de slug avant publication, ne pas écraser |
| `422 …` | champ invalide | corriger, une seule nouvelle tentative |
| `415 unsupported_image` | format | convertir en WebP |
| réseau | panne Fly ou locale | réessayer une fois, puis signaler |
| `gh` refusé | authentification | faire le reste, signaler que la PR n'a pas été ouverte |

Ne jamais boucler sur une erreur.

## 11. Règles invariantes

* Le blog engage Hermann : exactitude, pas de vécu inventé, pas d'exagération.
* Confidentialité : section 9 du guide de style.
* Un article par exécution de rédaction. Slug stable après publication.
* Ne jamais supprimer un article ni réutiliser un slug du registre.
* Ne jamais afficher, enregistrer ou committer le jeton.
