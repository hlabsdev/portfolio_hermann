defmodule PortfolioHermannWeb.Seo do
  @moduledoc """
  Métadonnées de partage et de référencement.

  Une LiveView assigne `:meta` (voir `article_meta/1`) ; le layout racine en
  tire la description, les balises Open Graph / Twitter, l'URL canonique et le
  JSON-LD. Sans `:meta`, le layout garde les valeurs génériques du portfolio.
  """

  alias PortfolioHermann.Articles

  @site_name "Hermann GOLO"
  @author "Komi Kekeli Hermann GOLO"

  def site_name, do: @site_name
  def author, do: @author

  def default_meta do
    %{
      description:
        "Portfolio de Komi Kekeli Hermann GOLO, ingénieur logiciel, DevOps et Lead Developer basé à Lomé. Projets, expertise et parcours.",
      og_type: "website",
      og_title: "Komi Kekeli Hermann GOLO · Portfolio",
      og_description: "Ingénierie logicielle, DevOps et delivery de produits numériques.",
      image: nil,
      canonical: nil,
      noindex: false,
      json_ld: nil
    }
  end

  @doc "Fusionne les métadonnées d'une page avec les valeurs par défaut."
  def meta(nil), do: default_meta()
  def meta(page_meta) when is_map(page_meta), do: Map.merge(default_meta(), page_meta)

  def base_url, do: PortfolioHermannWeb.Endpoint.url()

  def absolute_url(nil), do: nil
  def absolute_url("http" <> _ = url), do: url
  def absolute_url("/" <> _ = path), do: base_url() <> path
  def absolute_url(path), do: base_url() <> "/" <> path

  def article_url(%{"slug" => slug}), do: base_url() <> "/blog/" <> slug

  @doc "Métadonnées d'une page article ; `preview?` interdit l'indexation."
  def article_meta(article, preview? \\ false) do
    description = description(article)
    image = absolute_url(article["cover_url"])

    %{
      description: description,
      og_type: "article",
      og_title: article["title"],
      og_description: description,
      image: image,
      canonical: article_url(article),
      noindex: preview?,
      published_at: article["published_at"],
      updated_at: article["updated_at"],
      tags: article["tags"] || [],
      json_ld: if(preview?, do: nil, else: article_json_ld(article, description, image))
    }
  end

  def blog_index_meta do
    %{
      description:
        "Retours d'expérience de Hermann GOLO : Elixir, Phoenix, DevOps, données, IA appliquée et produits numériques en Afrique de l'Ouest.",
      og_title: "Articles · Hermann GOLO",
      og_description: "Notes et retours d'expérience en ingénierie logicielle.",
      canonical: base_url() <> "/blog"
    }
  end

  @doc "Résumé de l'article, sinon début du corps, borné à 160 caractères."
  def description(article) do
    source =
      case String.trim(article["summary"] || "") do
        "" -> strip_markdown(article["body"] || "")
        summary -> summary
      end

    truncate(source, 160)
  end

  @doc "Encode du JSON-LD sans risque de fermer la balise `<script>`."
  def encode_json_ld(nil), do: nil
  def encode_json_ld(data), do: Jason.encode!(data, escape: :html_safe)

  defp article_json_ld(article, description, image) do
    %{
      "@context" => "https://schema.org",
      "@type" => "BlogPosting",
      "headline" => article["title"],
      "description" => description,
      "datePublished" => article["published_at"],
      "dateModified" => article["updated_at"] || article["published_at"],
      "inLanguage" => "fr",
      "keywords" => Enum.join(article["tags"] || [], ", "),
      "wordCount" => word_count(article["body"] || ""),
      "mainEntityOfPage" => article_url(article),
      "url" => article_url(article),
      "author" => %{"@type" => "Person", "name" => @author, "url" => base_url() <> "/about"},
      "publisher" => %{"@type" => "Person", "name" => @author}
    }
    |> maybe_put("image", image)
  end

  defp maybe_put(map, _key, nil), do: map
  defp maybe_put(map, key, value), do: Map.put(map, key, value)

  defp word_count(body), do: body |> String.split(~r/\s+/, trim: true) |> length()

  defp strip_markdown(text) do
    text
    |> String.replace(~r/```.*?```/s, " ")
    |> String.replace(~r/!\[[^\]]*\]\([^)]*\)/, " ")
    |> String.replace(~r/\[([^\]]*)\]\([^)]*\)/, "\\1")
    |> String.replace(~r/[#>*_`|~\-]+/, " ")
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end

  defp truncate(text, max) do
    if String.length(text) <= max do
      text
    else
      cut = String.slice(text, 0, max - 1)

      cut =
        case String.split(cut, " ") do
          [_single] -> cut
          words -> words |> Enum.drop(-1) |> Enum.join(" ")
        end

      String.trim_trailing(cut, " ,;:.") <> "…"
    end
  end

  @doc false
  def visible_articles, do: Articles.list_published()
end
