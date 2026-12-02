# Guide de style du blog

Ce guide fixe la voix des articles et la grille de relecture. Il s'applique à la
rédaction, à la relecture à J+5 et aux versions sociales. Les règles de
procédure (API, étapes, erreurs) sont dans
[blog-automation-task.md](blog-automation-task.md).

## 1. Pour qui on écrit

Un développeur, un lead technique ou un décideur technique francophone, souvent
en Afrique de l'Ouest, qui doit livrer avec des contraintes réelles : budget,
connectivité, équipe réduite, maintenance non financée. Il lit pour décider ou
pour éviter une erreur, pas pour se divertir.

Chaque article doit lui laisser **une décision qu'il peut prendre lundi matin**.

## 2. La voix

* **Première personne, au passé pour le vécu, au présent pour l'analyse.**
  « J'ai choisi… parce que… » puis « Ce choix tient tant que… ».
* **Un ingénieur qui explique à un pair.** Pas de pédagogie descendante (« il
  est important de comprendre que »), pas de ton commercial.
* **Concret avant abstrait.** Chaque idée générale est suivie, dans les trois
  phrases, d'un exemple, d'un chiffre public, d'un extrait de code ou d'une
  commande.
* **Les limites font partie du propos.** Chaque article a une section qui dit
  où l'approche casse. Le dire une fois, clairement, sans s'excuser.
* **Tutoiement interdit, vouvoiement rare.** Parler du lecteur à la troisième
  personne (« une équipe qui… ») ou à la première du pluriel (« on »).

## 3. Le vécu : seulement ce qui est vrai

C'est la règle la plus importante : le blog engage Hermann.

* Une anecdote, un incident, une date, un chiffre ou une décision **vécus**
  doivent venir des [notes de vécu](blog-facts/) du sujet, ou du dépôt lui-même
  (code, historique Git) quand l'article parle de ce portfolio.
* Si les notes de vécu n'existent pas ou sont vides : écrire l'article à partir
  de l'architecture et des pratiques (« dans ce type de projet, … »), **sans
  inventer de scène à la première personne**, et le signaler dans le rapport.
* Ne jamais inventer : chiffres internes, durées (« en trois semaines »),
  volumes (« 40 000 documents »), citations de collègues, réactions de clients.
* En cas de doute sur un fait vécu, l'écrire avec un marqueur
  `[À CONFIRMER : …]` dans le brouillon. L'article ne peut pas être programmé
  tant qu'il en reste un : la tâche l'envoie en `draft` et le signale.

## 4. Structure d'un article

| Partie | Contenu | Longueur indicative |
| --- | --- | --- |
| Accroche | Une situation concrète et son enjeu, sans préambule | 80 à 150 mots |
| Thèse | Une phrase qui dit ce que l'article défend | 1 phrase, en fin d'accroche |
| Contexte | Contraintes réelles : équipe, budget, infrastructure, délais | 1 section H2 |
| Corps | 3 à 5 sections H2, une idée chacune, avec code, tableau ou schéma | 150 à 350 mots par section |
| Limites | Où l'approche casse, ce que je ferais autrement | 1 section H2 |
| Ce que j'en retiens | Encadré `> [!TIP]` ou liste de 3 à 5 points actionnables | 60 à 120 mots |
| Conclusion | Une ouverture courte, pas un résumé | 2 à 4 phrases |

Total : 1 200 à 1 800 mots, 5 à 8 H2. Les titres H2 disent ce que la section
apprend (« Le mapping avant le modèle »), pas son thème (« Le mapping »).

## 5. Titres, résumé, tags

* **Titre** : 50 à 70 caractères, une promesse précise. Ni question rhétorique,
  ni « Comment… », ni « Guide complet », ni nombre racoleur (« 7 astuces »).
* **Résumé** (`summary`) : **130 à 160 caractères**, une ou deux phrases. Il
  sert de meta description et de texte de partage : il doit donner envie de
  cliquer sans rien promettre que l'article ne tienne pas.
* **Slug** : 3 à 6 mots en kebab-case, sans date ni mot vide.
* **Tags** : 2 à 4, pris de préférence dans la liste déjà utilisée sur le blog
  (`node scripts/blog-publish.mjs list` les montre).

## 6. Phrases et vocabulaire

* Phrases de 12 à 25 mots en moyenne ; varier, mais pas de phrase de plus de
  40 mots.
* Paragraphes de 2 à 5 phrases.
* Un terme technique anglais est accepté s'il est l'usage du métier (*rollback*,
  *feature flag*) ; en italique à la première occurrence. Sinon, le mot français.
* Typographie française : espace insécable avant `: ; ! ?`, guillemets « »,
  apostrophe ’ autorisée.
* Chiffres : en chiffres à partir de 10, unités espacées (`512 Mo`, `9 h`).

### Tics à supprimer à la relecture

Ces formules ont déjà été repérées dans les articles publiés ou sont typiques
d'un texte généré. Elles sont **interdites** :

| À éviter | Pourquoi | Préférer |
| --- | --- | --- |
| « C'est la partie dont je suis le plus content » | autosatisfaction sans information | dire ce que la solution permet |
| « Il faut le dire clairement », « Soyons honnêtes » | annonce au lieu de dire | dire la chose directement |
| « X, pas Y » répété (« c'est un choix, pas une fatalité ») | effet de style mécanique | une fois par article au maximum |
| « J'assume ce choix » | défensif | expliquer la condition de validité |
| « Dans un monde où… », « À l'ère de l'IA… » | ouverture creuse | commencer par la situation concrète |
| « Plongeons dans… », « Décortiquons… » | ton de tutoriel générique | supprimer |
| « Il est important / crucial / essentiel de… » | adjectif vide | dire la conséquence |
| « robuste », « puissant », « incontournable », « révolutionnaire » | superlatifs sans preuve | une mesure ou rien |
| « En conclusion », « Pour résumer » | redondant | aller à l'ouverture |
| Listes de trois adjectifs (« simple, rapide et fiable ») | rythme artificiel | garder celui qui est prouvé |
| Question rhétorique suivie de sa réponse | procédé répétitif | affirmation |

## 7. Code, tableaux, figures

* Chaque bloc de code a une langue (` ```elixir `), tient en moins de 30 lignes
  et **a été exécuté ou compilé** pendant la rédaction quand c'est possible.
  Sinon, le présenter comme un extrait (« schéma de la requête ») et ne pas
  prétendre qu'il tourne tel quel.
* Pas de secret, de nom d'hôte interne, d'adresse IP ou d'identifiant client
  dans le code.
* Un tableau dès qu'on compare au moins deux options sur au moins deux critères.
* Au moins une figure dans le corps en plus de la couverture, générée avec
  `scripts/blog_images.py`. Texte alternatif descriptif (ce que montre la
  figure, pas « image »).

## 8. Sources

* Toute affirmation externe (version, chiffre, comportement documenté,
  actualité) porte un lien vers sa source primaire : documentation officielle,
  changelog, annonce, article daté. Sources 2025-2026 en priorité.
* Liens dans le texte, sur les mots qui décrivent la source, jamais « cliquez
  ici ». Pas de section « Sources » en vrac en fin d'article, sauf notes de bas
  de page.
* Aucun lien vers un concurrent direct d'un client, aucun lien d'affiliation.

## 9. Confidentialité

Jamais : OIF, Sanlam Allianz, Assemblée nationale du Togo, noms de clients de
microfinance, noms de personnes, montants, documents internes, captures
d'écran clientes. Décrire la catégorie de problème (« une institution
parlementaire », « une institution de microfinance ») et l'architecture
générique.

## 10. Versions sociales

* **LinkedIn** (900 à 1 300 caractères) : varier le format d'un article à
  l'autre. Pas toujours « Cinq choses que je retiens ». Formats possibles :
  * une scène vécue puis la leçon (si les notes de vécu le permettent) ;
  * une erreur fréquente et sa correction ;
  * un avant/après chiffré (chiffres publics uniquement) ;
  * une question ouverte aux pairs, en fin de post, une fois sur trois au plus.
  Lien vers l'article à la fin. 0 à 3 hashtags, jamais d'emoji en début de ligne.
* **X** : un post seul de moins de 280 caractères, et un fil de 3 posts dont le
  premier se suffit à lui-même.
* Indiquer en tête du fichier le format LinkedIn utilisé, pour varier au
  suivant.

## 11. Grille de relecture

À appliquer à la relecture à J+5, et par l'auteur avant tout envoi. Chaque
point est noté OK, À CORRIGER (avec la correction) ou À CONFIRMER (question à
Hermann).

1. Le titre fait 50 à 70 caractères et promet quelque chose de précis.
2. Le résumé fait 130 à 160 caractères.
3. L'accroche entre dans une situation concrète dès la première phrase.
4. La thèse tient en une phrase et l'article la défend jusqu'au bout.
5. Chaque fait vécu est présent dans les notes de vécu ou dans le dépôt.
6. Aucun marqueur `[À CONFIRMER` ne reste.
7. Chaque affirmation externe a un lien, et chaque lien répond (HTTP 200).
8. Aucune formule de la liste des tics.
9. Une section « Limites » existe et dit vraiment où l'approche casse.
10. Les blocs de code ont une langue, moins de 30 lignes, aucun secret.
11. Aucune donnée confidentielle (section 9).
12. 1 200 à 1 800 mots, 5 à 8 H2, au moins une figure dans le corps.
13. Le rendu de l'aperçu privé est correct : tableaux, listes, images, code.
