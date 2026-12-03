defmodule ToolboxWeb.Components.PackageVersionSelector do
  use Phoenix.Component

  @doc """
  Renders a version selector for a package.

  ## Examples

      <.package_version_selector
        versions={@package.versions}
        current_version={@current_version}
        latest_stable_version={@package.latest_stable_version}
      />
  """
  attr :versions, :list,
    required: true,
    doc: "List of tuples containing version and retirement status"

  attr :current_version, :string, required: true, doc: "Currently selected version"

  attr :latest_stable_version, :string,
    required: true,
    doc: "Latest stable version of the package"

  attr :class, :string, default: "", doc: "Additional classes to be merged with the default ones"

  def package_version_selector(assigns) do
    ~H"""
    <form phx-change="version-change" phx-ignore-missing-id>
      <select
        name="version"
        class={"h-9 py-2 border-0 outline -outline-offset-1 outline-stroke rounded-md bg-surface sm:w-60 leading-[17px] sm:leading-[19px] text-[14px] sm:text-[16px] #{@class}"}
      >
        <option
          :for={%{version: version, is_retired?: is_retired?} <- @versions}
          value={version}
          selected={version == @current_version}
        >
          <%= if is_retired? do %>
            {version} (Retired)
          <% else %>
            {version} {if @latest_stable_version == version, do: "(Last stable)"}
          <% end %>
        </option>
      </select>
    </form>
    """
  end
end
