defmodule Toolbox.MCP.RouterTest do
  use ToolboxWeb.ConnCase, async: true

  alias Toolbox.MCP.Router

  test "rejects a request without an authorization header", %{conn: conn} do
    assert {:unauthorized, "Bearer"} = Router.connect(build_session(), conn)
  end

  test "rejects a non-Bearer authorization header", %{conn: conn} do
    conn = put_req_header(conn, "authorization", "Basic dXNlcjpwYXNz")

    assert {:unauthorized, "Bearer"} = Router.connect(build_session(), conn)
  end

  test "rejects an unknown API key", %{conn: conn} do
    conn = put_req_header(conn, "authorization", "Bearer obs_" <> String.duplicate("a", 30))

    assert {:unauthorized, "Bearer"} = Router.connect(build_session(), conn)
  end

  test "assigns the key's user on a valid API key", %{conn: conn} do
    user = create(:user)
    {:ok, _api_key, token} = Toolbox.ApiKeys.create_api_key(user.id, %{name: "test"})
    conn = put_req_header(conn, "authorization", "Bearer " <> token)

    assert {:ok, session} = Router.connect(build_session(), conn)
    assert session.assigns.current_user.id == user.id
  end

  defp build_session, do: Phantom.Session.new(nil, router: Router)
end
