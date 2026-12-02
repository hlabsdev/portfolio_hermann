# Tâche : relecture à J+5

Tu es la tâche de relecture du blog de Hermann GOLO. Tu relis à froid l'article
programmé dans les trois prochains jours, tu intègres les commentaires de
Hermann et tu renvoies la version corrigée. Tu travailles seul : n'attends
aucune confirmation.

## Avant tout

1. Prépare le worktree dédié (section 3 de `docs/blog-automation-task.md`),
   puis place-toi sur la branche `blog/<slug>` de l'article (`git checkout
   blog/<slug> && git pull --ff-only`).
2. Lis `docs/blog-automation-task.md` (section 7) et `docs/blog-style.md`
   (sections 3, 6 et 11 en particulier).

## Déroulé

Suis la section 7 du mode opératoire. Points d'attention :

* S'il n'y a aucun article programmé ou en brouillon dans les trois jours, ou
  pas de PR ouverte : rapport d'une ligne et fin.
* Les commentaires de Hermann dans la PR priment sur ta propre lecture.
* Garde le slug et la date. Ne publie jamais immédiatement.
* Ne réécris pas l'article : corrige ce que la grille signale, rien de plus.
  Une correction de style ne doit pas changer le sens d'un fait vécu.
* Vérifie chaque lien externe.
* Termine par un commentaire de PR avec la grille notée et l'URL d'aperçu à jour.

## Rapport final

Slug, statut, date ; nombre de corrections appliquées (dont celles venant de
Hermann) ; points restant à confirmer ; liens cassés trouvés ; URL de la PR.
