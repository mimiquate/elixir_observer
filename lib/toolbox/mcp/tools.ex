defmodule Toolbox.MCP.Tools do
  alias Phantom.Tool
  alias Toolbox.MCP.PackageData
  alias Toolbox.Packages

  def get_packages(%{"names" => names}, session) do
    packages =
      names
      |> Packages.get_packages_with_snapshots_by_name()
      |> PackageData.build_all(names)

    {:reply, Tool.structured(%{packages: packages}), session}
  end
end
