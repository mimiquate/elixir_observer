defmodule ToolboxWeb.RouterTest do
  use ToolboxWeb.ConnCase, async: true

  describe "/mcp" do
    test "rejects JSON-RPC batches", %{conn: conn} do
      batch = [
        %{jsonrpc: "2.0", id: 1, method: "tools/list"},
        %{jsonrpc: "2.0", id: 2, method: "tools/list"}
      ]

      conn =
        conn
        |> put_req_header("content-type", "application/json")
        |> post("/mcp", Jason.encode!(batch))

      assert json_response(conn, 400) == %{
               "jsonrpc" => "2.0",
               "id" => nil,
               "error" => %{"code" => -32600, "message" => "Batch requests are not supported"}
             }
    end

    test "rejects requests with an Origin header", %{conn: conn} do
      conn =
        conn
        |> put_req_header("origin", "https://example.com")
        |> post("/mcp", %{jsonrpc: "2.0", id: 1, method: "tools/list"})

      assert json_response(conn, 403) == %{
               "jsonrpc" => "2.0",
               "id" => nil,
               "error" => %{"code" => -32000, "message" => "Origin not allowed"}
             }
    end
  end
end
