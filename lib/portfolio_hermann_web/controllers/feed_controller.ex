defmodule PortfolioHermannWeb.FeedController do
  @moduledoc """
  `sitemap.xml` et flux RSS du blog. Seuls les articles publiés et dont la date
  est passée y figurent : brouillons et articles programmés restent invisibles.
  """

  use PortfolioHermannWeb, :controller

  alias PortfolioHermann.Articles
  alias PortfolioHermannWeb.{Helpers, Seo}

  @static_pages ["/", "/about", "/projects", "/blog", "/contact"]
  @feed_size 20

  def sitemap(conn, _params) do
    base = Seo.base_url()
    articles = Articles.list_published()

    pages =
      Enum.map(@static_pages, &url_entry(base <> &1, nil)) ++
        Enum.map(
          articles,
          &url_entry(Seo.article_url(&1), &1["updated_at"] || &1["published_at"])
        )

    body = """
    <?xml version="1.0" encoding="UTF-8"?>
    <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
    #{Enum.join(pages, "\n")}
    </urlset>
    """

    xml(conn, body, "application/xml")
  end

  def rss(conn, _params) do
    base = Seo.base_url()
    articles = Articles.list_published() |> Enum.take(@feed_size)

    last_build =
      case articles do
        [latest | _] -> rfc822(latest["published_at"])
        [] -> rfc822(nil)
      end

    items = Enum.map_join(articles, "\n", &rss_item/1)

    body = """
    <?xml version="1.0" encoding="UTF-8"?>
    <rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom" xmlns:content="http://purl.org/rss/1.0/modules/content/">
    <channel>
    <title>Articles · Hermann GOLO</title>
    <link>#{base}/blog</link>
    <atom:link href="#{base}/blog/feed.xml" rel="self" type="application/rss+xml" />
    <description>#{escape(Seo.blog_index_meta().description)}</description>
    <language>fr</language>
    <lastBuildDate>#{last_build}</lastBuildDate>
    #{items}
    </channel>
    </rss>
    """

    xml(conn, body, "application/rss+xml")
  end

  defp rss_item(article) do
    url = Seo.article_url(article)

    categories = Enum.map_join(article["tags"] || [], "", &"<category>#{escape(&1)}</category>")

    enclosure =
      case Seo.absolute_url(article["cover_url"]) do
        nil -> ""
        image -> ~s(<enclosure url="#{escape(image)}" type="#{image_type(image)}" length="0" />)
      end

    html = Helpers.md_to_html(article["body"] || "") |> absolutize_links()

    """
    <item>
    <title>#{escape(article["title"])}</title>
    <link>#{url}</link>
    <guid isPermaLink="true">#{url}</guid>
    <pubDate>#{rfc822(article["published_at"])}</pubDate>
    <description>#{escape(Seo.description(article))}</description>
    <content:encoded><![CDATA[#{String.replace(html, "]]>", "]]]]><![CDATA[>")}]]></content:encoded>
    #{categories}#{enclosure}
    </item>
    """
  end

  defp url_entry(loc, nil), do: "<url><loc>#{escape(loc)}</loc></url>"

  defp url_entry(loc, lastmod) do
    "<url><loc>#{escape(loc)}</loc><lastmod>#{String.slice(lastmod, 0, 10)}</lastmod></url>"
  end

  # Les lecteurs RSS n'ont pas de base : /article-media/... doit être absolu.
  defp absolutize_links(html) do
    String.replace(html, ~r/(src|href)="\//, "\\1=\"#{Seo.base_url()}/")
  end

  defp image_type(url) do
    case Path.extname(url) |> String.downcase() do
      ".png" -> "image/png"
      ".gif" -> "image/gif"
      ext when ext in [".jpg", ".jpeg"] -> "image/jpeg"
      _ -> "image/webp"
    end
  end

  defp rfc822(nil), do: Calendar.strftime(DateTime.utc_now(), "%a, %d %b %Y %H:%M:%S +0000")

  defp rfc822(iso) do
    case DateTime.from_iso8601(iso) do
      {:ok, dt, _} ->
        Calendar.strftime(DateTime.shift_zone!(dt, "Etc/UTC"), "%a, %d %b %Y %H:%M:%S +0000")

      _ ->
        rfc822(nil)
    end
  end

  defp escape(nil), do: ""

  defp escape(text) do
    text
    |> to_string()
    |> String.replace("&", "&amp;")
    |> String.replace("<", "&lt;")
    |> String.replace(">", "&gt;")
    |> String.replace("\"", "&quot;")
    |> String.replace("'", "&apos;")
  end

  defp xml(conn, body, type) do
    conn
    |> put_resp_content_type(type)
    |> put_resp_header("cache-control", "public, max-age=900")
    |> send_resp(200, body)
  end
end
