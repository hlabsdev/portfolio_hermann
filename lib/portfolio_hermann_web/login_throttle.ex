defmodule PortfolioHermannWeb.LoginThrottle do
  @moduledoc """
  Limite les échecs de connexion à l'administration : au-delà de
  `@max_failures` échecs en `@window_seconds` pour une même IP, les tentatives
  suivantes sont refusées jusqu'à la fin de la fenêtre.

  Stockage ETS en mémoire (une seule machine Fly) : un redémarrage remet les
  compteurs à zéro, ce qui reste acceptable pour un frein anti-brute-force.
  """

  use GenServer

  @table __MODULE__
  @max_failures 5
  @window_seconds 15 * 60

  def start_link(_opts), do: GenServer.start_link(__MODULE__, nil, name: __MODULE__)

  @impl true
  def init(nil) do
    :ets.new(@table, [:named_table, :public, :set, write_concurrency: true])
    schedule_cleanup()
    {:ok, nil}
  end

  @impl true
  def handle_info(:cleanup, state) do
    cutoff = now() - @window_seconds
    :ets.select_delete(@table, [{{:_, :_, :"$1"}, [{:<, :"$1", cutoff}], [true]}])
    schedule_cleanup()
    {:noreply, state}
  end

  @doc "`:ok` si l'IP peut encore tenter, `{:error, seconds_left}` sinon."
  def check(ip) do
    case lookup(ip) do
      {count, started} when count >= @max_failures ->
        {:error, max(started + @window_seconds - now(), 1)}

      _ ->
        :ok
    end
  end

  def record_failure(ip) do
    case lookup(ip) do
      nil -> :ets.insert(@table, {ip, 1, now()})
      {_count, _started} -> :ets.update_counter(@table, ip, {2, 1})
    end

    :ok
  end

  def reset(ip) do
    if table?(), do: :ets.delete(@table, ip)
    :ok
  end

  @doc """
  IP du client. Derrière le proxy Fly, `remote_ip` est celle du proxy : on lit
  `fly-client-ip`, que le proxy Fly écrase systématiquement.
  """
  def client_ip(conn) do
    case Plug.Conn.get_req_header(conn, "fly-client-ip") do
      [ip | _] when ip != "" -> ip
      _ -> conn.remote_ip |> :inet.ntoa() |> to_string()
    end
  end

  defp lookup(ip) do
    with true <- table?(),
         [{^ip, count, started}] <- :ets.lookup(@table, ip),
         true <- started + @window_seconds > now() do
      {count, started}
    else
      false -> expire(ip)
      _ -> nil
    end
  end

  defp expire(ip) do
    if table?(), do: :ets.delete(@table, ip)
    nil
  end

  defp table?, do: :ets.whereis(@table) != :undefined
  defp now, do: System.system_time(:second)
  defp schedule_cleanup, do: Process.send_after(self(), :cleanup, :timer.minutes(5))
end
