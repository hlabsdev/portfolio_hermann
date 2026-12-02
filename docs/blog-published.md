# Registre des articles de blog

Copie lisible, tenue par la tâche de rédaction. La source de vérité est l'API
(`node scripts/blog-publish.mjs list`) ; la maintenance mensuelle signale les
écarts. Une ligne par article, le plus récent en haut. Ne jamais réutiliser un
slug présent ici.

| Date d'envoi | Titre | Slug | Statut | Publication | Sujet de la banque cloture |
| --- | --- | --- | --- | --- | --- |
| 02/12/2026 | Microfinance offline-first : synchroniser sans perdre une écriture | microfinance-offline-first-synchronisation | scheduled | 08/12/2026 | C1 |
| 01/12/2026 | Recherche sémantique pour des PME francophones : du mapping au ranking | recherche-semantique-pme-francophones | published | 01/12/2026 | B3 |
| 22/11/2026 | Un blog Phoenix LiveView qui se publie tout seul | blog-phoenix-autopublication | published | 22/11/2026 | A1 |
| 12/11/2026 | Transcrire les débats parlementaires sans trahir la parole publique | transcription-debats-parlementaires | published | 12/11/2026 | B1 |

Notes :

* Statuts possibles : `draft`, `scheduled`, `published`.
* L'URL publique est toujours `https://portfolio-hermann.fly.dev/blog/<slug>`.
* En cas de suppression volontaire d'un article, conserver la ligne et ajouter
  `supprime` dans la colonne Statut.
