defmodule ToolboxWeb.Router do
  use ToolboxWeb, :router

  import Oban.Web.Router
  import TowerWeb.Router

  pipeline :browser do
    plug RemoteIp, headers: ["fly-client-ip"]
    plug ToolboxWeb.PlugAttack
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {ToolboxWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :admin do
    plug :admin_basic_auth
  end

  pipeline :mcp do
    plug RemoteIp, headers: ["fly-client-ip"]
    plug ToolboxWeb.PlugAttack
    plug ToolboxWeb.PlugAttackMCP
    plug :reject_batches
  end

  scope "/mcp" do
    pipe_through [:mcp]

    forward "/", Phantom.Plug, router: Toolbox.MCP.Router, origins: []
  end

  scope "/", ToolboxWeb do
    pipe_through [:browser]

    live "/", HomeLive, private: %{seo: true}
    live "/about", AboutLive, private: %{seo: true}

    live "/packages/:name", PackageLive, private: %{seo: true}
    live "/packages/:name/:version", PackageLive
    live "/searches/:term", SearchLive

    live "/categories", CategoryIndexLive, private: %{seo: true}
    live "/categories/:permalink", CategoryLive, private: %{seo: true}

    live "/profile", ProfileLive

    get "/auth/github", AuthController, :authorize
    get "/auth/github/callback", AuthController, :callback
    get "/auth/logout", AuthController, :logout
  end

  scope "/admin", ToolboxWeb do
    pipe_through [:browser, :admin]

    oban_dashboard("/oban")

    import Phoenix.LiveDashboard.Router
    live_dashboard "/dashboard", metrics: ToolboxWeb.Telemetry
    tower_dashboard("/errors")
  end

  defp admin_basic_auth(conn, _opts) do
    Plug.BasicAuth.basic_auth(conn, Application.fetch_env!(:toolbox, :admin_basic_auth))
  end

  # JSON-RPC batches would run many tool calls in a single throttled request.
  # MCP removed JSON-RPC batching in 2025-06-18.
  defp reject_batches(%{body_params: %{"_json" => requests}} = conn, _opts)
       when is_list(requests) do
    conn
    |> put_status(:bad_request)
    |> json(%{
      jsonrpc: "2.0",
      id: nil,
      error: %{code: -32600, message: "Batch requests are not supported"}
    })
    |> halt()
  end

  defp reject_batches(conn, _opts), do: conn
end
