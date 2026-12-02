# Versions sociales — microfinance-offline-first-synchronisation

Format LinkedIn utilisé : **une erreur fréquente et sa correction** (le précédent, B3, était une liste « Cinq choses que je retiens »).

Article : https://portfolio-hermann.fly.dev/blog/microfinance-offline-first-synchronisation
Publication programmée : 8 décembre 2026, 09:00 UTC
Image à joindre : la couverture de l'article (ratio 16:9).

## X (Twitter) — post unique (210 caractères avec lien compté à 23, limite 280)

```
Une app de microfinance hors ligne ne doit pas synchroniser des soldes, mais un journal d'opérations immuables, avec un identifiant créé sur le téléphone. Le renvoi devient sans risque.

https://portfolio-hermann.fly.dev/blog/microfinance-offline-first-synchronisation
```

## X — fil de 3 posts

**Post 1/3 (194 car.)**

```
Un agent de crédit hors ligne pendant trois jours ne doit perdre ni doubler aucun remboursement. La clé : synchroniser des opérations immuables, pas des lignes de table.

https://portfolio-hermann.fly.dev/blog/microfinance-offline-first-synchronisation
```

**Post 2/3 (209 car.)**

```
L'identifiant de chaque opération naît sur le téléphone (UUIDv7). Côté serveur, une contrainte d'unicité et un INSERT … ON CONFLICT DO NOTHING suffisent : une coupure en plein envoi se règle en renvoyant tout.
```

**Post 3/3 (182 car.)**

```
Le serveur reste juge. Une opération devenue invalide (prêt soldé entre-temps) n'est pas supprimée : elle revient au téléphone en « rejected », avec un motif, et un humain la traite.
```

## LinkedIn (1 198 caractères)

```
Erreur fréquente dans les applications de terrain hors ligne : synchroniser des lignes de table avec la règle « le dernier qui écrit gagne ».

Pour une fiche client, c'est discutable. Pour un remboursement de microfinance, c'est une perte d'argent : si deux agents modifient le même solde hors ligne, l'une des deux écritures disparaît.

La correction tient en trois décisions :

→ Le téléphone ne modifie jamais un solde. Il ajoute une opération à un journal local, et une erreur se corrige par une contre-passation.
→ Chaque opération reçoit son identifiant au moment de la saisie, sur le téléphone. Le serveur s'en sert comme clé d'idempotence : un envoi interrompu se rejoue sans créer de doublon.
→ Le serveur accepte ou rejette, et un rejet reste visible avec son motif. L'argent a été encaissé sur le terrain : quelqu'un doit décider quoi en faire.

Les soldes, eux, ne remontent jamais : le serveur les recalcule.

L'article détaille le schéma de la file locale, un extrait d'API idempotente testé, et les cas où l'approche casse (double décaissement, téléphone perdu) :
https://portfolio-hermann.fly.dev/blog/microfinance-offline-first-synchronisation

#Microfinance #Flutter #Architecture
```
