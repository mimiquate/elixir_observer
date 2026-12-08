defmodule Toolbox.MCP.ToolsTest do
  use Toolbox.DataCase, async: true

  import Phantom.Test

  alias Toolbox.MCP.PackageData
  alias Toolbox.MCP.Router
  alias Toolbox.Packages

  setup do
    Phantom.Test.start(router: Router)
    user = create(:user)

    {:ok, session: build_session(Router, assigns: %{current_user: user})}
  end

  describe "get_packages" do
    test "returns the data of each requested package", %{session: session} do
      {:ok, package} = create(:package)
      {:ok, _} = create(:hexpm_snapshot, package_id: package.id)

      result = call_tool(session, :get_packages, %{names: [package.name]})

      assert result.structuredContent == %{
               packages: [package.name |> Packages.get_package_by_name() |> PackageData.build()]
             }
    end

    test "keeps request order and marks unknown names", %{session: session} do
      {:ok, a} = create(:package)
      {:ok, b} = create(:package)

      result = call_tool(session, :get_packages, %{names: [b.name, "missing", a.name]})

      refute Map.get(result, :isError)

      assert [
               %{name: b_name},
               %{name: "missing", error: "not_found"},
               %{name: a_name}
             ] = result.structuredContent.packages

      assert b_name == b.name
      assert a_name == a.name
    end

    test "rejects an empty list", %{session: session} do
      session
      |> call_tool(:get_packages, %{names: []})
      |> assert_jsonrpc_error(
        code: -32602,
        data: %{validation_errors: ["Field names: length 0 is less than minimum 1"]}
      )
    end

    test "rejects more than 10 names", %{session: session} do
      names = Enum.map(1..11, &"pkg_#{&1}")

      session
      |> call_tool(:get_packages, %{names: names})
      |> assert_jsonrpc_error(
        code: -32602,
        data: %{validation_errors: ["Field names: length 11 is greater than maximum 10"]}
      )
    end
  end
end
