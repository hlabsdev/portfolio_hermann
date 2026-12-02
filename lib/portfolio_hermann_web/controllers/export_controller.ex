defmodule PortfolioHermannWeb.ExportController do
  @moduledoc """
  Sauvegarde hors site : `GET /api/export` renvoie une archive `.tar.gz` du
  répertoire de données (JSON + images téléversées), protégée par le même
  jeton que l'API de publication. Utilisée par la tâche de maintenance
  mensuelle (`node scripts/blog-publish.mjs backup`).
  """

  use PortfolioHermannWeb, :controller

  alias PortfolioHermann.Projects
  alias PortfolioHermannWeb.ArticleApiController

  def create(conn, _params) do
    case ArticleApiController.authorize(conn) do
      :ok -> send_archive(conn)
      {:error, :unauthorized} -> error(conn, 401, "unauthorized", "Invalid bearer token")
      {:error, _} -> error(conn, 503, "not_configured", "Publishing API is not configured")
    end
  end

  defp send_archive(conn) do
    data_dir = Projects.data_dir()
    files = archive_files(data_dir)
    stamp = Calendar.strftime(DateTime.utc_now(), "%Y%m%d-%H%M%S")

    archive =
      Path.join(
        System.tmp_dir!(),
        "portfolio-export-#{stamp}-#{System.unique_integer([:positive])}.tar.gz"
      )

    entries =
      Enum.map(files, &{String.to_charlist(&1), String.to_charlist(Path.join(data_dir, &1))})

    case :erl_tar.create(String.to_charlist(archive), entries, [:compressed]) do
      :ok ->
        conn =
          conn
          |> put_resp_content_type("application/gzip")
          |> put_resp_header(
            "content-disposition",
            ~s(attachment; filename="portfolio-data-#{stamp}.tar.gz")
          )
          |> put_resp_header("x-export-files", Integer.to_string(length(files)))
          |> send_file(200, archive)

        File.rm(archive)
        conn

      {:error, reason} ->
        File.rm(archive)
        error(conn, 500, "export_failed", inspect(reason))
    end
  end

  # Chemins relatifs : JSON à la racine et tout le contenu de uploads/,
  # sans les fichiers temporaires d'écriture atomique.
  defp archive_files(data_dir) do
    (Path.wildcard(Path.join(data_dir, "*.json")) ++
       Path.wildcard(Path.join(data_dir, "uploads/**/*")))
    |> Enum.filter(&File.regular?/1)
    |> Enum.reject(&String.contains?(Path.basename(&1), ".tmp."))
    |> Enum.map(&Path.relative_to(&1, data_dir))
    |> Enum.sort()
  end

  defp error(conn, status, code, message) do
    conn |> put_status(status) |> json(%{ok: false, error: %{code: code, message: message}})
  end
end
