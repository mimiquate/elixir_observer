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
  end
end
