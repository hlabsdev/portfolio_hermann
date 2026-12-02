defmodule PortfolioHermannWeb.ArticlePreview do
  @moduledoc """
  Liens d'aperçu signés pour les articles en brouillon ou programmés.

  Le jeton est lié à l'identifiant de l'article (pas au slug) et expire après
  14 jours. La page d'aperçu est marquée `noindex` et n'apparaît ni dans la
  liste, ni dans le sitemap, ni dans le flux RSS. Cela remplace l'ancienne
  vérification par publication temporaire.
  """

  @salt "article preview"
  @max_age 14 * 24 * 3600

  def sign(%{"id" => id}), do: Phoenix.Token.sign(PortfolioHermannWeb.Endpoint, @salt, id)

  def url(article) do
    PortfolioHermannWeb.Seo.base_url() <>
      "/blog/" <> article["slug"] <> "?" <> URI.encode_query(%{"preview" => sign(article)})
  end

  @doc "Vrai si `token` est un jeton d'aperçu valide pour cet article."
  def valid?(_article, nil), do: false

  def valid?(%{"id" => id}, token) when is_binary(token) do
    case Phoenix.Token.verify(PortfolioHermannWeb.Endpoint, @salt, token, max_age: @max_age) do
      {:ok, ^id} -> true
      _ -> false
    end
  end

  def valid?(_article, _token), do: false
end
