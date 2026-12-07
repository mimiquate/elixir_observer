defmodule Toolbox.MCP.Router do
  import Plug.Conn, only: [get_req_header: 2]

  alias Toolbox.ApiKeys
  alias Phantom.Session

  @moduledoc """
  Elixir Observer has Hex and GitHub data about Elixir packages, to help
  agents decide which packages to use or stop using. Observer reports the
  data; the agent draws the conclusion.
  """

  use Phantom.Router,
    name: "Elixir Observer",
    instructions: @moduledoc

  @impl true
  def connect(session, conn) do
    case authenticate(get_req_header(conn, "authorization")) do
      {:ok, user} ->
        {:ok,
         session
         |> Session.assign(:current_user, user)}

      :error ->
        {:unauthorized, "Bearer"}
    end
  end

  defp authenticate(["Bearer " <> token]), do: ApiKeys.authenticate(token)
  defp authenticate(_header), do: :error
end
