# Versions sociales — recherche-semantique-pme-francophones

Article : https://portfolio-hermann.fly.dev/blog/recherche-semantique-pme-francophones
Publication programmée : 8 décembre 2026, 09:00 UTC
Image à joindre : la couverture de l'article (ratio 16:9).

## X (Twitter) — post unique (259 caractères, limite 280)

```
Chercher en français ne se règle pas avec un modèle : mapping, synonymes métier, BM25, kNN et fusion RRF.

Ce que j'ai appris en construisant une recherche documentaire francophone :
https://portfolio-hermann.fly.dev/blog/recherche-semantique-pme-francophones
```

## X — fil de 3 posts

**Post 1/3 (266 car.)**

```
Un moteur de recherche n'est pas un modèle d'embeddings. En français, l'élision, les accents, les sigles et les synonymes métier décident d'abord de la qualité. Le mapping avant le modèle.

https://portfolio-hermann.fly.dev/blog/recherche-semantique-pme-francophones
```

**Post 2/3 (248 car.)**

```
BM25 et vecteurs ne s'opposent pas. La fusion RRF combine les rangs sans calibrer deux échelles de scores — et Elasticsearch le fait nativement. Requête prête à adapter :

https://portfolio-hermann.fly.dev/blog/recherche-semantique-pme-francophones
```

**Post 3/3 (175 car.)**

```
Sans jeu de requêtes annotées, on optimise à l'aveugle. 60 requêtes graduées suffisent à trancher entre deux configurations. C'est l'investissement le plus rentable du projet.
```

## LinkedIn (1 007 caractères, limite 3 000)

```
Chercher « note d'honoraires » et trouver la bonne facture : voilà le genre de requête qui décide de l'utilité d'une recherche documentaire.

Dans les projets francophones que j'ai menés, le modèle d'embeddings n'était jamais le point de départ. Le mapping, l'analyse du français et les synonymes métier faisaient l'essentiel. Les vecteurs ajoutaient la paraphrase ; RRF combinait BM25 et kNN sans calibrage de scores.

Cinq choses que je retiens :

1. Le mapping avant le modèle : élision, accents, stemmer léger, champs séparés.
2. Les synonymes métier se construisent avec le métier et se testent un par un.
3. Les identifiants exacts restent du ressort de BM25, pas des vecteurs.
4. RRF fusionne des classements hétérogènes sans calibrer leurs scores.
5. Un jeu de 60 requêtes annotées vaut mieux qu'un changement de modèle.

Article complet (méthode, mapping, requête RRF et évaluation) :
https://portfolio-hermann.fly.dev/blog/recherche-semantique-pme-francophones

#Elasticsearch #Recherche #IA #Data
```

## Hashtags de secours

#Elasticsearch #Recherche #IA #Data #DéveloppementLogiciel

## Conseils de diffusion

* Joindre la couverture aux deux plateformes.
* Sur X, publier le post 1 puis les réponses dans les minutes qui suivent.
* Sur LinkedIn, publier entre 8 h et 10 h en semaine ; garder le lien dans le corps du post.
* Répondre aux commentaires dans la première heure : la portée en dépend.
* Le lien public ne sera actif qu'à partir du 8 décembre 2026 à 09:00 UTC.
