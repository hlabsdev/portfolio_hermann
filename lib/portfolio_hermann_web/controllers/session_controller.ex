defmodule PortfolioHermannWeb.SessionController do
  use PortfolioHermannWeb, :controller

  alias PortfolioHermannWeb.LoginThrottle

  def new(conn, _params) do
    if get_session(conn, :admin) do
      redirect(conn, to: ~p"/admin/projects")
    else
      render(conn, :new)
    end
  end

  def create(conn, %{"login" => %{"password" => password}}) do
    ip = LoginThrottle.client_ip(conn)

    with :ok <- LoginThrottle.check(ip),
         true <- valid_admin_password?(password) do
      LoginThrottle.reset(ip)

      conn
      |> configure_session(renew: true)
      |> put_session(:admin, true)
      |> put_flash(:info, "Connecté avec succès!")
      |> redirect(to: ~p"/admin/projects")
    else
      {:error, seconds_left} ->
        conn
        |> put_status(429)
        |> put_flash(
          :error,
          "Trop de tentatives. Réessayez dans #{div(seconds_left + 59, 60)} min."
        )
        |> render(:new)

      false ->
        LoginThrottle.record_failure(ip)

        conn
        |> put_flash(:error, "Mot de passe incorrect")
        |> render(:new)
    end
  end

  def create(conn, _params), do: redirect(conn, to: ~p"/admin/login")

  defp valid_admin_password?(password) when is_binary(password) do
    case System.fetch_env("ADMIN_PASSWORD") do
      {:ok, expected} when expected != "" -> Plug.Crypto.secure_compare(password, expected)
      _ -> false
    end
  end

  defp valid_admin_password?(_), do: false

  def delete(conn, _params) do
    conn
    |> clear_session()
    |> put_flash(:info, "Déconnecté avec succès.")
    |> redirect(to: ~p"/")
  end
end
