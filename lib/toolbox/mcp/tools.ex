defmodule Toolbox.MCP.Tools do
  alias Phantom.Tool
  alias Toolbox.MCP.PackageData
  alias Toolbox.Packages

  def get_packages(%{"names" => names}, session) do
    found =
      names
      |> Packages.get_packages_with_snapshots_by_name()
      |> Map.new(&{&1.name, &1})

    entries =
      Enum.map(names, fn name ->
        case Map.fetch(found, name) do
          {:ok, package} -> PackageData.build(package)
          :error -> %{name: name, error: "not_found"}
        end
      end)

    {:reply, Tool.structured(%{packages: entries}), session}
  end
end
