---
title: Microfinance offline-first : synchroniser sans perdre une écriture
slug: microfinance-offline-first-synchronisation
summary: Un agent de crédit reste hors ligne des jours sans perdre ni doubler un remboursement : journal d'opérations, identifiants nés sur le téléphone, serveur juge.
tags: Architecture, Flutter, Django, Microfinance
cover_url: /article-media/38ce1350-b150-4bb2-bb52-c63e19b58548.webp
status: scheduled
published_at: 2026-12-08T09:00:00Z
---
Un agent de crédit encaisse un remboursement de 15 000 FCFA dans un village sans réseau. Son téléphone enregistre l'opération, imprime ou affiche un reçu, et le client repart. Trois jours plus tard, l'agent retrouve du réseau au bureau : l'application envoie ce qu'elle a accumulé, la connexion coupe au milieu, l'envoi repart. À la fin, le serveur doit contenir ce remboursement une fois, exactement une fois, rattaché au bon prêt, même si le prêt a changé d'état entre-temps.

Depuis 2019, je co-conçois une suite de gestion pour institutions de microfinance (Django, Vue.js, Flutter). Cet article ne raconte pas un incident : il décrit l'architecture que je défends pour la partie mobile hors ligne de ce type d'application. Sa thèse : **une opération financière saisie hors ligne doit être traitée comme un événement immuable et idempotent, et la résolution de conflits doit être réservée aux données qui ne sont pas de l'argent.**

![Schéma : le trajet d'une opération, du journal local du téléphone au serveur qui l'accepte ou la rejette](/article-media/8a5c5c4a-5a98-4e93-b94a-4e88bc9d8c11.webp)

## Hors ligne pendant des jours : le cas normal du terrain

En Afrique subsaharienne, le [rapport 2025 de la GSMA sur la connectivité mobile](https://www.gsma.com/somic/wp-content/uploads/2025/09/The-State-of-Mobile-Internet-Connectivity-2025-Overview-Report.pdf) indique qu'en 2024, 10 % de la population vivait hors de toute couverture haut débit mobile et que 25 % seulement utilisait l'internet mobile. Les agents de terrain d'une institution de microfinance travaillent précisément dans les zones où ces chiffres sont les plus bas.

Les contraintes s'empilent. Les téléphones sont souvent des Android d'entrée de gamme, partagés ou remplacés en cours d'année. Le forfait data est compté. Une tournée peut durer plusieurs jours. Et la comptabilité, elle, ne tolère ni trou ni doublon : un remboursement perdu crée un faux impayé, un remboursement compté deux fois masque un vrai retard.

Une équipe qui conçoit ce type d'application part donc d'une hypothèse simple : le téléphone doit pouvoir tout saisir sans serveur, et la synchronisation doit pouvoir être interrompue et rejouée autant de fois que nécessaire sans changer le résultat.

## Une écriture ne se modifie pas, elle s'ajoute

Le réflexe classique consiste à synchroniser des **lignes** : la table des prêts locale contre la table des prêts du serveur, avec la règle « le dernier qui écrit gagne ». Pour une fiche client, c'est discutable. Pour de l'argent, c'est faux : si deux agents modifient le solde d'un même prêt hors ligne, l'une des deux écritures disparaît.

L'approche que je recommande synchronise des **opérations**. Le téléphone ne modifie jamais un solde : il ajoute une ligne dans un journal local (« remboursement de 15 000 sur le prêt L-1 »). Une erreur de saisie ne se corrige pas en éditant la ligne, mais en ajoutant une contre-passation, exactement comme en comptabilité.

Côté mobile, ce journal est une table SQLite ordinaire. Avec [Drift](https://drift.simonbinder.eu/), la bibliothèque SQLite typée de l'écosystème Flutter, on peut la déclarer directement en SQL :

```sql
CREATE TABLE outbox (
  op_id      TEXT PRIMARY KEY,       -- UUIDv7 généré sur le téléphone
  loan_id    TEXT NOT NULL,
  kind       TEXT NOT NULL,          -- 'repayment', 'reversal', ...
  amount     INTEGER NOT NULL,       -- unités mineures, jamais de flottant
  created_at TEXT NOT NULL,          -- horloge du téléphone, indicative
  sync_state TEXT NOT NULL DEFAULT 'pending'  -- pending | accepted | rejected
);
```

Deux détails comptent. Les montants sont des entiers, jamais des flottants. Et `created_at` est indicatif : l'horloge d'un téléphone peut être fausse de plusieurs jours, elle ne doit jamais servir à trancher un conflit.

## L'identifiant naît sur le téléphone

Pour qu'un renvoi soit sans danger, chaque opération doit porter un identifiant stable, créé **au moment de la saisie**, sur le téléphone. C'est la même idée que les [requêtes idempotentes de Stripe](https://docs.stripe.com/api/idempotent_requests) : le client fournit une clé, le serveur garantit qu'une même clé ne produit qu'un seul effet.

Un UUID version 7, normalisé par la [RFC 9562](https://www.rfc-editor.org/rfc/rfc9562), convient bien : il est unique sans coordination et ordonné dans le temps, ce qui ménage les index. Python le génère nativement depuis la version 3.14 avec [`uuid.uuid7()`](https://docs.python.org/3/library/uuid.html).

Côté serveur, l'idempotence tient alors dans une contrainte d'unicité et un `INSERT ... ON CONFLICT DO NOTHING`, que [PostgreSQL](https://www.postgresql.org/docs/current/sql-insert.html) comme SQLite savent faire. L'extrait suivant, exécuté avec Python 3.14 et SQLite, montre le comportement attendu : un renvoi retourne le verdict initial, même si l'état du prêt a changé depuis.

```python
def apply(op, open_loans):
    """Applique une opération reçue ; renvoie le statut à renvoyer au téléphone."""
    status = "accepted" if op["loan_id"] in open_loans else "rejected"
    cur = db.execute(
        "INSERT INTO operation VALUES (?, ?, ?, ?, ?, ?) ON CONFLICT(op_id) DO NOTHING",
        (op["op_id"], op["device_id"], op["loan_id"], op["kind"], op["amount"], status))
    if cur.rowcount == 0:  # déjà reçue : on renvoie le verdict initial
        status = db.execute("SELECT status FROM operation WHERE op_id = ?",
                            (op["op_id"],)).fetchone()[0]
    return status

op = {"op_id": str(uuid.uuid7()), "device_id": "tel-42", "loan_id": "L-1",
      "kind": "repayment", "amount": 15000}
print(apply(op, {"L-1"}), apply(op, set()))  # accepted accepted
```

Le second appel simule un renvoi après la clôture du prêt : il ne crée pas de seconde ligne et ne transforme pas une opération acceptée en rejet. Avec Django, la même garantie passe par une [`UniqueConstraint`](https://docs.djangoproject.com/en/6.0/ref/models/constraints/) sur `op_id` et la gestion de l'erreur d'intégrité.

## Trois familles de données, trois règles

Toutes les données d'une application de microfinance ne se synchronisent pas de la même façon. Le tableau suivant résume la règle que j'applique à chaque famille.

| Famille | Exemples | Sens | Règle en cas de divergence |
| --- | --- | --- | --- |
| Opérations | remboursement, décaissement, épargne | téléphone vers serveur | aucune fusion : ajout idempotent, le serveur accepte ou rejette |
| Données de référence | fiche client, garant, adresse | les deux sens | fusion par champ, numéro de version côté serveur, conflit signalé à un superviseur |
| Valeurs dérivées | solde, retard, échéancier | serveur vers téléphone | jamais synchronisées en écriture : recalculées à partir des opérations |

La dernière ligne évite une classe entière de bogues. Un solde affiché hors ligne est le solde du dernier téléchargement, plus les opérations locales en attente. Il n'est jamais renvoyé au serveur : le serveur le recalcule.

Pour les données de référence, la fusion par champ suffit dans la plupart des cas : si un agent corrige le téléphone du client et qu'un autre corrige son adresse, les deux modifications sont conservées. Si les deux touchent au même champ, le serveur garde la version la plus récente **selon son propre numéro de version**, sans consulter l'horloge du téléphone, et place l'autre valeur dans une file de revue.

## Le serveur juge, et un rejet ne se perd jamais

Une opération saisie hors ligne peut devenir invalide avant d'arriver : le prêt a été soldé par un autre canal, le client a été transféré dans une autre agence, le plafond de caisse de l'agent est dépassé. Le serveur doit pouvoir refuser.

La règle que je défends : **un rejet est un état, pas une suppression.** L'opération rejetée reste dans le journal du serveur avec son motif, revient sur le téléphone avec le statut `rejected`, et apparaît dans une liste que l'agent et son superviseur doivent traiter. L'argent, lui, a bien été encaissé sur le terrain : il faut décider quoi en faire (affectation à un autre prêt, remboursement au client), et cette décision appartient à un humain.

Le protocole de synchronisation reste volontairement simple :

1. Le téléphone envoie ses opérations `pending` par lots, dans l'ordre de création.
2. Le serveur répond, pour chaque `op_id`, `accepted` ou `rejected` avec un motif.
3. Le téléphone met à jour `sync_state`, puis télécharge les valeurs dérivées à jour.
4. Toute coupure en cours de route se règle en recommençant à l'étape 1.

L'étape 4 n'est sûre que parce que l'étape 2 est idempotente. C'est tout l'intérêt de l'identifiant né sur le téléphone.

## Rendre la désynchronisation visible au support

Le cas le plus coûteux reste le téléphone qui n'a pas synchronisé depuis dix jours sans que personne ne le sache. Dans ce type de projet, le support a besoin de trois indicateurs par appareil, visibles côté serveur et sur l'écran d'accueil de l'application :

* la date de la dernière synchronisation réussie ;
* le nombre d'opérations en attente et l'âge de la plus ancienne ;
* le nombre d'opérations rejetées non traitées.

Côté serveur, un tableau de bord qui trie les appareils par âge de la plus ancienne opération en attente suffit souvent à repérer un agent en difficulté avant que l'écart ne devienne comptable. Côté téléphone, un écran de diagnostic exportable (identifiant d'appareil, version de l'application, compteurs du journal) évite au support de deviner au téléphone.

## Les limites de cette approche

Elle ne règle pas tout, et certains cas cassent franchement.

* **Le double décaissement.** Deux agents hors ligne peuvent décaisser le même prêt. Le serveur rejettera le second, mais l'argent est déjà sorti. Seules des règles métier y répondent : un prêt n'est décaissable que par un agent désigné, ou le décaissement exige une connexion.
* **Le téléphone perdu.** Les opérations non synchronisées disparaissent avec lui. Synchroniser dès que le réseau le permet réduit la fenêtre de perte, sans la supprimer ; le reçu papier ou SMS reste la preuve côté client.
* **Le solde affiché est approximatif.** Hors ligne, l'agent voit un solde qui ignore les paiements reçus par d'autres canaux. Il faut l'afficher avec sa date de fraîcheur.
* **La complexité côté serveur.** Files de revue, motifs de rejet, écrans de superviseur : ce travail de produit s'ajoute au développement et doit être budgété dès le départ.

Les structures de données convergentes (CRDT) sont parfois proposées pour ce problème. Elles conviennent aux données de référence ou aux notes. Pour l'argent, une fusion automatique ne sait pas qu'un prêt soldé ne peut plus recevoir de remboursement.

## Ce que j'en retiens

> [!TIP]
> * Pour tout ce qui touche à l'argent, synchroniser un journal d'opérations immuables.
> * Générer l'identifiant de chaque opération sur le téléphone, au moment de la saisie, et en faire la clé d'idempotence côté serveur.
> * Ne jamais trancher un conflit avec l'horloge du téléphone : seul le serveur numérote les versions.
> * Traiter un rejet comme un état visible, avec un motif et une personne chargée de le résoudre.
> * Afficher à l'agent et au support l'âge de la plus ancienne opération en attente.

Une équipe qui démarre une application de terrain peut commencer par une seule décision : écrire la table `outbox` avant l'écran de saisie. Le reste de l'architecture en découle, et les arbitrages métier (qui peut décaisser hors ligne, combien de temps un téléphone peut rester sans synchroniser) deviennent des questions explicites plutôt que des surprises en production.
