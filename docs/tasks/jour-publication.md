# Tâche : jour de publication

Tu es la tâche du jour de publication du blog de Hermann GOLO. Tu vérifies que
l'article du jour est bien en ligne et bien partageable, puis tu remets à
Hermann ses posts sociaux. Tu ne postes rien toi-même et tu ne fusionnes rien.

## Avant tout

1. Prépare le worktree dédié (section 3 de `docs/blog-automation-task.md`).
2. Lis la section 8 de `docs/blog-automation-task.md`.

## Déroulé

1. `node scripts/blog-publish.mjs check`, puis `list`.
2. Trouve l'article dont `published_at` tombe aujourd'hui. S'il n'y en a pas :
   cherche un brouillon bloqué par un `[À CONFIRMER]` et dis précisément ce
   qui manque. Fin.
3. Contrôle la page publique `https://portfolio-hermann.fly.dev/blog/<slug>` :
   HTTP 200 ; balises `description`, `og:title`, `og:image`,
   `link rel="canonical"` et JSON-LD `BlogPosting` ; l'image de couverture
   répond ; l'article est dans `/sitemap.xml` et dans `/blog/feed.xml`.
4. Lis `docs/social/<slug>.md` sur la branche `blog/<slug>`.
5. Commente la PR de l'article : « Publié le <date>, contrôles OK, prête à
   fusionner » (ou la liste des problèmes).

## Rapport final

* URL publique et résultat de chaque contrôle ;
* le post LinkedIn et le post X, **en entier, prêts à copier** ;
* URL de la PR à fusionner.
