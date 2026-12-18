defmodule ToolboxWeb.PlugAttackMCP do
  use PlugAttack

  import Plug.Conn, only: [get_req_header: 2, halt: 1, send_resp: 3]

  @storage {PlugAttack.Storage.Ets, ToolboxWeb.PlugAttackMCP.Storage}

  rule "throttle by api key", conn do
    conn
    |> get_req_header("authorization")
    |> api_key_hash()
    |> throttle(
      period: 60_000,
      limit: Application.fetch_env!(:toolbox, __MODULE__)[:limit],
      storage: @storage
    )
  end

  def block_action(conn, {:throttle, _data}, _opts) do
    conn
    |> send_resp(:too_many_requests, "Too Many Requests\n")
    |> halt()
  end

  defp api_key_hash(["Bearer " <> token]), do: :crypto.hash(:sha256, token)
  defp api_key_hash(_header), do: nil
end
