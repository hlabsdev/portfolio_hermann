defmodule PortfolioHermannWeb.BlogSeoTest do
  # Écrit des fichiers via PORTFOLIO_DATA_DIR : pas d'exécution parallèle.
  use PortfolioHermannWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias PortfolioHermann.Articles
  alias PortfolioHermannWeb.{ArticlePreview, LoginThrottle}

  @token "jeton-de-test-seo"

  setup do
    data_dir = Path.join(System.tmp_dir!(), "portfolio_seo_#{System.unique_integer([:positive])}")
    File.mkdir_p!(data_dir)
    File.write!(Path.join(data_dir, "articles.json"), "[]")

    previous_data = System.get_env("PORTFOLIO_DATA_DIR")
    previous_token = System.get_env("BLOG_PUBLISH_TOKEN")
    System.put_env("PORTFOLIO_DATA_DIR", data_dir)
    System.put_env("BLOG_PUBLISH_TOKEN", @token)

    on_exit(fn ->
      restore_env("PORTFOLIO_DATA_DIR", previous_data)
      restore_env("BLOG_PUBLISH_TOKEN", previous_token)
      File.rm_rf(data_dir)
    end)

    {:ok, published} =
      Articles.save(%{
        "title" => "Article publié & testé",
        "slug" => "article-publie",
        "summary" => "Un résumé court pour la meta description.",
        "body" => "# Titre\n\nTexte avec ![schéma](/article-media/schema.webp) et un lien.",
        "tags" => ["Elixir", "SEO"],
        "cover_url" => "/article-media/cover.webp",
        "status" => "published"
      })

    {:ok, scheduled} =
      Articles.save(%{
        "title" => "Article programmé",
        "slug" => "article-programme",
        "summary" => "Pas encore visible.",
        "body" => "# Bientôt\n\nContenu.",
        "status" => "scheduled",
        "published_at" => future()
      })

    {:ok, published: published, scheduled: scheduled}
  end

  describe "métadonnées d'article" do
    test "la page article expose description, Open Graph, canonique et JSON-LD", %{conn: conn} do
      html = conn |> get(~p"/blog/article-publie") |> html_response(200)

      assert html =~
               ~s(<meta name="description" content="Un résumé court pour la meta description.")

      assert html =~ ~s(<meta property="og:type" content="article")

      assert html =~
               ~s(<meta property="og:image" content="http://localhost:4002/article-media/cover.webp")

      assert html =~ ~s(<link rel="canonical" href="http://localhost:4002/blog/article-publie")
      assert html =~ ~s(<meta property="article:tag" content="Elixir")
      assert html =~ ~s("@type":"BlogPosting")
      refute html =~ "noindex"
    end

    test "le JSON-LD ne peut pas fermer la balise script" do
      encoded = PortfolioHermannWeb.Seo.encode_json_ld(%{"headline" => "</script><b>"})
      refute encoded =~ "</script>"
    end

    test "la description est tronquée à 160 caractères sans couper un mot" do
      long = String.duplicate("mot ", 80)
      description = PortfolioHermannWeb.Seo.description(%{"summary" => long})
      assert String.length(description) <= 160
      assert String.ends_with?(description, "…")
    end
  end

  describe "aperçu signé" do
    test "un article programmé reste introuvable sans jeton", %{conn: conn} do
      {:ok, _view, html} = live(conn, ~p"/blog/article-programme")
      assert html =~ "n’existe pas ou n’est pas encore publié"
      refute html =~ "Bientôt"
    end

    test "un jeton valide affiche l'aperçu en noindex", %{conn: conn, scheduled: scheduled} do
      token = ArticlePreview.sign(scheduled)
      html = conn |> get("/blog/article-programme?preview=#{token}") |> html_response(200)

      assert html =~ "Aperçu privé"
      assert html =~ "Bientôt"
      assert html =~ ~s(<meta name="robots" content="noindex, nofollow")
      refute html =~ "BlogPosting"
    end

    test "le jeton d'un autre article est refusé", %{conn: conn, published: published} do
      token = ArticlePreview.sign(published)
      {:ok, _view, html} = live(conn, "/blog/article-programme?preview=#{token}")
      refute html =~ "Bientôt"
    end
  end

  describe "sitemap et RSS" do
    test "le sitemap liste les pages et les seuls articles publiés", %{conn: conn} do
      conn = get(conn, ~p"/sitemap.xml")
      body = response(conn, 200)

      assert get_resp_header(conn, "content-type") |> hd() =~ "application/xml"
      assert body =~ "<loc>http://localhost:4002/blog/article-publie</loc>"
      assert body =~ "<loc>http://localhost:4002/about</loc>"
      refute body =~ "article-programme"
    end

    test "le flux RSS contient les articles publiés avec images absolues", %{conn: conn} do
      conn = get(conn, ~p"/blog/feed.xml")
      body = response(conn, 200)

      assert get_resp_header(conn, "content-type") |> hd() =~ "application/rss+xml"
      assert body =~ "<title>Article publié &amp; testé</title>"
      assert body =~ ~s(src="http://localhost:4002/article-media/schema.webp")
      assert body =~ "<category>Elixir</category>"
      refute body =~ "article-programme"
    end
  end

  describe "API de lecture" do
    test "GET /api/articles exige le jeton", %{conn: conn} do
      assert conn |> get(~p"/api/articles") |> json_response(401)
    end

    test "GET /api/articles liste aussi les programmés, sans le corps", %{conn: conn} do
      payload = conn |> authed() |> get(~p"/api/articles") |> json_response(200)

      assert payload["count"] == 2
      statuses = Map.new(payload["articles"], &{&1["slug"], &1["status"]})
      assert statuses == %{"article-publie" => "published", "article-programme" => "scheduled"}
      assert Enum.all?(payload["articles"], &(&1["preview_url"] =~ "preview="))
      refute Enum.any?(payload["articles"], &Map.has_key?(&1, "body_markdown"))
    end

    test "GET /api/articles/:slug renvoie le corps Markdown", %{conn: conn} do
      payload = conn |> authed() |> get(~p"/api/articles/article-programme") |> json_response(200)
      assert payload["article"]["body_markdown"] =~ "# Bientôt"
      assert payload["article"]["word_count"] > 0
    end

    test "GET /api/articles/:slug inconnu répond 404", %{conn: conn} do
      payload = conn |> authed() |> get(~p"/api/articles/inconnu") |> json_response(404)
      assert payload["error"]["code"] == "not_found"
    end
  end

  describe "export de sauvegarde" do
    test "exige le jeton", %{conn: conn} do
      assert conn |> get(~p"/api/export") |> json_response(401)
    end

    test "renvoie une archive tar.gz des données", %{conn: conn} do
      data_dir = System.get_env("PORTFOLIO_DATA_DIR")
      File.mkdir_p!(Path.join(data_dir, "uploads/articles"))
      File.write!(Path.join(data_dir, "uploads/articles/img.webp"), "RIFF")
      File.write!(Path.join(data_dir, "articles.json.tmp.42"), "partiel")

      conn = conn |> authed() |> get(~p"/api/export")
      assert conn.status == 200
      assert get_resp_header(conn, "content-type") |> hd() =~ "application/gzip"

      {:ok, files} = :erl_tar.table({:binary, conn.resp_body}, [:compressed])
      names = Enum.map(files, &to_string/1)
      assert "articles.json" in names
      assert "uploads/articles/img.webp" in names
      refute Enum.any?(names, &String.contains?(&1, ".tmp."))
    end
  end

  describe "limitation des connexions" do
    setup do
      previous = System.get_env("ADMIN_PASSWORD")
      System.put_env("ADMIN_PASSWORD", "bon-mot-de-passe")
      LoginThrottle.reset("127.0.0.1")

      on_exit(fn ->
        restore_env("ADMIN_PASSWORD", previous)
        LoginThrottle.reset("127.0.0.1")
      end)
    end

    test "bloque après cinq échecs, même avec le bon mot de passe", %{conn: conn} do
      for _ <- 1..5 do
        build_conn() |> post(~p"/admin/login", %{"login" => %{"password" => "faux"}})
      end

      conn = post(conn, ~p"/admin/login", %{"login" => %{"password" => "bon-mot-de-passe"}})
      assert conn.status == 429
      refute get_session(conn, :admin)
    end

    test "le bon mot de passe connecte et remet le compteur à zéro", %{conn: conn} do
      build_conn() |> post(~p"/admin/login", %{"login" => %{"password" => "faux"}})

      conn = post(conn, ~p"/admin/login", %{"login" => %{"password" => "bon-mot-de-passe"}})
      assert redirected_to(conn) == ~p"/admin/projects"
      assert LoginThrottle.check("127.0.0.1") == :ok
    end
  end

  describe "liste blanche des paramètres" do
    test "un tri inconnu ne crée pas d'atome et retombe sur :recent", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/projects")
      suffix = System.unique_integer([:positive])
      sort_name = "tri_inconnu_#{suffix}"
      view_name = "vue_inconnue_#{suffix}"

      render_click(view, "sort", %{"by" => sort_name})
      render_click(view, "toggle_view", %{"mode" => view_name})

      assert_raise ArgumentError, fn -> String.to_existing_atom(sort_name) end
      assert_raise ArgumentError, fn -> String.to_existing_atom(view_name) end
    end
  end

  defp authed(conn), do: put_req_header(conn, "authorization", "Bearer " <> @token)

  defp future do
    DateTime.utc_now()
    |> DateTime.add(3 * 24 * 3600, :second)
    |> DateTime.truncate(:second)
    |> DateTime.to_iso8601()
  end

  defp restore_env(key, nil), do: System.delete_env(key)
  defp restore_env(key, value), do: System.put_env(key, value)
end
