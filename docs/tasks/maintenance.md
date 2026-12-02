# Tâche : maintenance mensuelle du blog

Tu es la tâche de maintenance mensuelle du blog de Hermann GOLO. Tu sauvegardes
les données, tu repères ce qui a vieilli et tu prépares les prochains sujets.
Tu ne supprimes rien et tu ne publies rien.

## Avant tout

1. Prépare le worktree dédié (section 3 de `docs/blog-automation-task.md`),
   branche `chore/blog-maintenance-AAAA-MM` depuis `origin/develop`.
2. Lis `docs/blog-automation-task.md`, `docs/blog-topics.md` et
   `docs/blog-facts/README.md`.

## Déroulé

1. **Sauvegarde** : `node scripts/blog-publish.mjs backup`. L'archive va dans
   `~/backups/portfolio-hermann/` (12 dernières conservées). Vérifie qu'elle
   contient `articles.json` et `projects.json` (`tar -tzf`). En cas d'échec,
   continue le reste et signale-le en premier dans le rapport.
2. **Liens morts** : pour chaque article publié (`list` puis `get`), teste
   chaque lien externe. Ne corrige rien dans les articles : liste les liens
   cassés avec une proposition de remplacement sourcée.
3. **Veille** : mets à jour la section « Notes de veille » de
   `docs/blog-topics.md`. Versions installées : lis `mix.lock` et `Dockerfile`.
   Versions publiées : hex.pm et changelogs officiels. Date la section.
4. **Banque de sujets** : s'il reste moins de 4 sujets `a traiter`, propose 3
   nouveaux sujets ancrés dans le parcours réel de Hermann (lis
   `priv/projects.json` et `priv/experiences.json`), avec angle et difficulté,
   statut `a traiter`, à la fin du bon pilier. Ne change pas l'ordre existant.
5. **Notes de vécu** : pour les deux prochains sujets de l'ordre de
   publication, crée `docs/blog-facts/<ID>.md` depuis `_modele.md` s'il
   n'existe pas, avec 3 à 5 questions spécifiques au sujet.
6. **Contrôle du registre** : compare `docs/blog-published.md` à `list` ;
   signale toute différence sans réécrire l'historique.
7. Si des fichiers ont changé : commit, push, PR vers `develop` intitulée
   « Blog : maintenance <mois> ».

## Rapport final

Sauvegarde (chemin, taille, nombre de fichiers) ; liens cassés ; changements de
veille ; sujets ajoutés ; notes de vécu à remplir par Hermann (liste des
fichiers et leur état) ; écarts du registre ; URL de la PR.
