defmodule ToolboxWeb.PlugAttackMCPTest do
  use ToolboxWeb.ConnCase, async: false

  describe "rate limiting" do
    test "throttles per API key after the configured limit", %{conn: conn} do
      assert %{status: 401} = mcp_request(conn, "obs_first")
      assert %{status: 429} = mcp_request(conn, "obs_first")
      assert %{status: 401} = mcp_request(conn, "obs_second")
    end
  end

  defp mcp_request(conn, token) do
    conn
    |> put_req_header("authorization", "Bearer " <> token)
    |> post("/mcp", %{jsonrpc: "2.0", id: 1, method: "tools/list"})
  end
end
