# Banque de sujets du blog

Réserve éditoriale des tâches de rédaction. Chaque sujet est ancré dans une
expérience réelle de Hermann et évite le tutoriel générique. La tâche prend le
premier sujet `a traiter` de l'ordre conseillé, lit ses
[notes de vécu](blog-facts/) (`blog-facts/<ID>.md`), le rédige, puis le passe à
`traite` (avec le slug utilisé) dans ce fichier et dans
[le registre](blog-published.md). La tâche de maintenance met à jour les notes
de veille et réalimente la banque.

Colonnes : `Statut` = `a traiter` | `en cours` | `traite` (codes sans accent,
recherchés tels quels par les tâches). `Difficulté` = effort de rédaction et de
vérification (1 = rapide, 5 = lourd).

## Pilier A — Elixir, Phoenix et exploitation en production

| # | Titre de travail | Angle | Statut | Difficulté |
| --- | --- | --- | --- | --- |
| A1 | Un blog Phoenix LiveView qui se publie tout seul | Dogfooding : ce portfolio, l'API privée, le volume persistant et les sauvegardes | traite (`blog-phoenix-autopublication`, 22/11/2026) | 2 |
| A2 | Phoenix sur Fly.io : ce que la persistance par volume change vraiment | Choix de stockage, sauvegardes, limites mono-région, migration vers Postgres/S3 | a traiter | 3 |
| A3 | LiveView en production : les pièges que la documentation ne dit pas | Sessions, mémoire, assignations, tests, observabilité | a traiter | 4 |

## Pilier B — IA appliquée et données

| # | Titre de travail | Angle | Statut | Difficulté |
| --- | --- | --- | --- | --- |
| B1 | Transcrire les débats d'une assemblée parlementaire sans trahir la parole publique | Pipeline audio, ASR, correction, GED, gouvernance des données | traite (`transcription-debats-parlementaires`, 12/11/2026) | 4 |
| B2 | Un modèle de ML sur GPU en production : latence, coûts et supervision | Déploiement GPU, ELK + Grafana, dérive de modèle, alerting | a traiter | 4 |
| B3 | Recherche sémantique pour des PME francophones : du mapping Elasticsearch au ranking | Analyse multilingue, synonymes métier, évaluation | traite (`recherche-semantique-pme-francophones`, 01/12/2026) | 3 |
| B4 | Un chatbot institutionnel ancré dans des documents officiels | RAG, sources citées, garde-fous, évaluation | a traiter | 4 |

## Pilier C — Fintech, microfinance et produits de terrain

| # | Titre de travail | Angle | Statut | Difficulté |
| --- | --- | --- | --- | --- |
| C1 | Microfinance offline-first : synchroniser sans perdre une écriture | Architecture Django/Flutter, conflits, files d'attente, support | a traiter | 4 |
| C2 | Facturation et primes : industrialiser un modèle actuariel en production | Pipeline Python, validation métier, traçabilité | a traiter | 4 |

## Pilier D — Ingénierie d'équipe et secteur public

| # | Titre de travail | Angle | Statut | Difficulté |
| --- | --- | --- | --- | --- |
| D1 | Keycloak : fédérer les identités d'applications hétérogènes | SSO, rôles, migrations, exploitation | a traiter | 3 |
| D2 | Livrer un logiciel public quand la maintenance n'est pas budgétée | Tests, documentation, reprise par une autre équipe | a traiter | 3 |
| D3 | Piloter une équipe distribuée avec Jira sans théâtre agile | Epics, stories, cadence, definition of done | a traiter | 2 |

## Ordre de publication conseillé

1. ~~**B1** — Transcrire les débats parlementaires~~ (publié le 12/11/2026)
2. ~~**A1** — Un blog Phoenix LiveView qui se publie tout seul~~ (publié le 22/11/2026)
3. ~~**B3** — Recherche sémantique pour des PME francophones~~ (programmé le 08/12/2026)
4. **C1** — Microfinance offline-first
5. **A2** — Phoenix sur Fly.io : persistance par volume
6. **D1** — Keycloak et fédération d'identités
7. **D2** — Maintenance d'un logiciel public non budgétée
8. **B2** — Modèle ML sur GPU en production
9. **D3** — Piloter une équipe distribuée sans théâtre agile
10. **C2** — Industrialiser un modèle actuariel
11. **B4** — Chatbot institutionnel ancré dans des documents officiels
12. **A3** — LiveView en production : les pièges

## Notes de veille (vérifiées le 4 décembre 2026)

À relire avant de rédiger, pour ne pas publier une version fausse :

* Versions installées au 4 décembre 2026 : Elixir 1.20.5 / OTP 29.1.2,
  Phoenix 1.8.17, LiveView 1.2.15, MDEx 0.14.7 (voir `mix.lock` et `Dockerfile`).
  Versions stables publiées le même jour : Elixir 1.20.5, Phoenix 1.8.17,
  LiveView 1.2.15 (à jour) ; MDEx 0.15.1 (le dépôt est en 0.14.7, mise à jour
  à planifier, hors périmètre de la maintenance).
  Ne pas annoncer Phoenix 1.9 ou LiveView 1.3 comme publiés : ils sont en
  développement.
* Les volumes Fly sont liés à une Machine, non répliqués, avec des snapshots ;
  vérifier la limite de taille dans la documentation avant de citer un chiffre.
* Les GPU hébergés chez Fly.io ne sont plus disponibles pour de nouveaux
  usages : ne pas proposer Fly comme plateforme d'inférence GPU.
* pgvector 0.9 est annoncé comme non publié : citer 0.8.x tant que la version
  n'est pas sortie.
* Vérifier toute version de bibliothèque sur son changelog ou sur hex.pm avant
  de l'écrire dans un article.

## Garde-fous communs

* Anonymiser les clients et retirer tout chiffre interne non public.
* Une source par affirmation externe ; sinon, retirer l'affirmation.
* Un seul sujet par article ; les détails techniques servent la thèse.
