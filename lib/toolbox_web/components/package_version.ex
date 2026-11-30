defmodule ToolboxWeb.Components.PackageVersion do
  use ToolboxWeb, :html

  import ToolboxWeb.Components.PackageVersionSelector
  import ToolboxWeb.Components.PackageResource, only: [package_resource: 1]
  import ToolboxWeb.Components.ErrorBanner, only: [error_banner: 1]
  import ToolboxWeb.Components.Icons.ChevronIcon
  import ToolboxWeb.Components.Icons.DocIcon
  import ToolboxWeb.Components.Icons.ChangelogIcon
  import ToolboxWeb.Components.Icons.DependenciesIcon
  import ToolboxWeb.Components.Icons.ElixirIcon
  import ToolboxWeb.Components.Icons.InspectIcon

  @doc """
  Renders the "Versions" section for a package.

  Shows the version selector, who published the selected version, and its
  details: Elixir requirement, dependencies and links to its docs, changelog
  and source. Renders an error state when the version data could not be loaded.

  ## Examples
    <.package_version
      package={@package}
      current_version={@current_version}
      version={@version}
      requirements_description={@requirements_description}
    />
  """
  attr :package, :map, required: true, doc: "The package being displayed"
  attr :current_version, :string, required: true, doc: "The selected version number"

  attr :version, :map,
    required: true,
    doc: "The selected version data, or nil when it could not be loaded"

  attr :requirements_description, :map,
    required: true,
    doc: "Descriptions of the dependencies, keyed by package name"

  def package_version(assigns) do
    ~H"""
    <section>
      <h2 class="flex items-center h-9 sm:h-auto mt-6 sm:mt-10 mb-3 sm:mb-8 text-[20px] leading-[24px] text-primary-text sm:text-[32px] sm:leading-[39px] font-semibold">
        Versions
      </h2>

      <div class="flex flex-col sm:flex-row sm:flex-wrap sm:items-center sm:justify-between gap-3 sm:gap-4">
        <div class="flex items-center gap-3 sm:gap-1">
          <div class="flex-1 min-w-0">
            <.package_version_selector
              versions={@package.versions}
              current_version={@current_version}
              latest_stable_version={@package.latest_stable_version}
              class="w-full"
            />
          </div>

          <div
            :if={
              @package.latest_stable_version &&
                @current_version != @package.latest_stable_version
            }
            class="flex-1 sm:flex-none"
          >
            <.link
              patch={~p"/packages/#{@package.name}"}
              {test_attrs(go_to_latest_version: true)}
              class={[
                "flex items-center justify-center h-9 px-3 py-2 leading-[15px] sm:leading-[19px] text-center outline -outline-offset-1 outline-stroke rounded-md bg-surface",
                "sm:h-auto sm:px-5 sm:outline-none sm:bg-transparent sm:font-medium",
                "text-[12px] sm:text-[16px] text-accent hover:underline"
              ]}
            >
              Go to latest version
            </.link>
          </div>
        </div>

        <div :if={@version} class="flex items-center order-first sm:order-none">
          <img
            :if={@version.published_by_email}
            class="w-8 rounded-full"
            src={gravatar_url(@version.published_by_email)}
          />
          <span class="text-[16px] leading-[19px] sm:text-[18px] sm:leading-[22px] ml-2 text-primary-text">Published</span>
          <span class="text-[16px] leading-[19px] sm:text-[18px] sm:leading-[22px] ml-2 text-secondary-text">
            {humanized_datetime(@version.published_at)}
          </span>
          <span
            :if={@version.published_by_username}
            class="text-[10px] leading-[12px] sm:text-[12px] sm:leading-[15px] mx-2 text-secondary-text"
          >
            •
          </span>
          <.user_link
            :if={@version.published_by_username}
            class="text-[16px] leading-[19px] sm:text-[18px] sm:leading-[22px] hover:underline"
            username={@version.published_by_username}
          />
        </div>
      </div>

      <%= if @version do %>
        <.error_banner
          :if={@version.retirement}
          class="mt-6 sm:mt-8"
          message={@version.retirement.message}
        >
          Version {@version.version} was retired. Reason: {@version.retirement.reason}
        </.error_banner>

        <div class="mt-6 sm:mt-8 grid grid-cols-1 sm:grid-cols-2 gap-3 sm:gap-8">
          <div class={[
            "bg-surface p-3 sm:p-5 rounded-lg outline outline-stroke -outline-offset-1",
            if(Enum.any?(@version.required), do: "h-fit", else: "flex flex-col")
          ]}>
            <div class="flex flex-wrap items-center justify-between gap-2">
              <div class="flex items-center">
                <.dependencies_icon class="size-5 sm:size-6" />
                <h3 class="ml-2 text-primary-text text-[20px] leading-[24px] sm:text-[24px] sm:leading-[29px] font-medium">
                  Dependencies
                </h3>
              </div>
              <span
                :if={Enum.any?(@version.required)}
                {test_attrs(dependencies_count: true)}
                class="text-[10px] leading-[12px] px-2 py-0.5 sm:px-5 sm:py-1 rounded-full outline-[0.5px] -outline-offset-[0.5px] sm:text-[16px] sm:leading-[19px] text-text-secondary-button outline-stroke bg-chip-bg"
              >
                {Enum.count(@version.required)} {ngettext(
                  "package",
                  "packages",
                  Enum.count(@version.required)
                )}
              </span>
            </div>

            <%= if Enum.any?(@version.required) do %>
              <div class="mt-2 py-4 max-h-[550px] flex flex-col gap-2 sm:gap-3 overflow-y-auto show-scrollbar">
                <div
                  :for={%{name: name, requirement: requirement} <- @version.required}
                  class="pb-2 sm:pb-3 px-3 border-b-[0.5px] border-divider last:pb-0 last:border-0"
                >
                  <div class="flex items-center gap-2 sm:items-end">
                    <.link
                      navigate={~p"/packages/#{name}"}
                      class="text-primary-text text-[14px] leading-[17px] sm:text-[18px] sm:leading-[22px] hover:underline"
                    >
                      {name}
                    </.link>
                    <span class="text-[14px] leading-[17px] sm:text-[16px] sm:leading-[19px] text-secondary-text">
                      {requirement}
                    </span>
                  </div>
                  <p class="mt-1 text-[10px] leading-[12px] sm:text-[14px] sm:leading-[17px] text-secondary-text">
                    {@requirements_description[name]}
                  </p>
                </div>
              </div>
            <% else %>
              <div
                class="flex-1 flex items-center justify-center mt-4"
                {test_attrs(dependencies_empty: true)}
              >
                <p class="text-primary-text text-[14px] sm:text-[18px]">
                  This package has no dependencies
                </p>
              </div>
            <% end %>

            <div :if={Enum.any?(@version.optional)} class="mt-2 sm:py-4">
              <div
                class="flex justify-between items-start px-3 py-4 sm:py-0 cursor-pointer"
                phx-click={
                  JS.toggle(
                    to: "#optional-deps-content",
                    in:
                      {"transition-all ease-out duration-300", "hidden opacity-0",
                       "block opacity-100"},
                    out:
                      {"transition-all ease-in duration-200", "block opacity-100", "hidden opacity-0"}
                  )
                  |> JS.toggle_class("rotate-90", to: "#optional-deps-chevron")
                  |> JS.toggle_class("-rotate-90", to: "#optional-deps-chevron")
                }
              >
                <div class="flex-1">
                  <h4 class="text-primary-text text-[14px] leading-[17px] sm:text-[18px] sm:leading-[22px] font-medium">
                    Optional Dependencies
                  </h4>

                  <p class="mt-3 text-[10px] leading-[12px] sm:text-[14px] sm:leading-[17px] sm:w-96 text-secondary-text">
                    Dependencies that are not required by default but can be installed or enable additional features or functionality
                  </p>
                </div>

                <.chevron_icon
                  id="optional-deps-chevron"
                  class="w-5 sm:w-6 shrink-0 fill-secondary-text rotate-90 transition-transform duration-300"
                />
              </div>

              <div id="optional-deps-content" class="mt-2 hidden opacity-0">
                <div class="sm:pt-4 max-h-[275px] flex flex-col gap-2 sm:gap-3 overflow-y-auto show-scrollbar">
                  <div
                    :for={%{name: name, requirement: requirement} <- @version.optional}
                    class="pb-2 sm:pb-3 px-3 border-b-[0.5px] border-divider last:pb-0 last:border-0"
                  >
                    <div class="flex items-center gap-2 sm:items-end">
                      <.link
                        navigate={~p"/packages/#{name}"}
                        class="text-primary-text text-[14px] leading-[17px] sm:text-[18px] sm:leading-[22px] hover:underline"
                      >
                        {name}
                      </.link>
                      <span class="text-[14px] leading-[17px] sm:text-[16px] sm:leading-[19px] text-secondary-text">
                        {requirement}
                      </span>
                    </div>
                    <p class="mt-1 text-[10px] leading-[12px] sm:text-[14px] sm:leading-[17px] text-secondary-text">
                      {@requirements_description[name]}
                    </p>
                  </div>
                </div>
              </div>
            </div>
          </div>

          <div class="flex flex-col gap-3 sm:gap-8">
            <div class="flex items-center p-3 sm:px-5 sm:py-3 rounded-lg outline outline-stroke -outline-offset-1 bg-surface">
              <.elixir_icon class="w-5 sm:w-6 shrink-0" />
              <span class="ml-2 text-primary-text text-[14px] leading-[17px] sm:text-[18px] sm:leading-[22px]">
                <%= if @version.elixir_requirement do %>
                  Elixir Version Requirement {@version.elixir_requirement}
                <% else %>
                  No Elixir Version Requirement Specified
                <% end %>
              </span>
            </div>

            <%!-- has_docs can be nil for records saved before this field was added.
                 We treat nil as true to maintain the existing behavior of showing
                 documentation links by default. Only explicitly false values will hide the link. --%>
            <.package_resource href={
              @package.docs_html_url && @version.has_docs != false &&
                @package.docs_html_url <> @version.version
            }>
              <:icon>
                <.doc_icon class="w-5 sm:w-6" />
              </:icon>
              <:text>
                {if @package.docs_html_url && @version.has_docs != false,
                  do: "Documentation for #{@version.version}",
                  else: "No documentation for #{@version.version}"}
              </:text>
            </.package_resource>

            <.package_resource href={@package.changelog_url}>
              <:icon>
                <.changelog_icon class="w-5 sm:w-6" />
              </:icon>
              <:text>
                {if @package.changelog_url,
                  do: "Changelog for #{@version.version}",
                  else: "No changelog for #{@version.version}"}
              </:text>
            </.package_resource>

            <.package_resource href={source_url(@package.name, @version.version)}>
              <:icon>
                <.inspect_icon class="w-5 sm:w-6" />
              </:icon>
              <:text>
                Inspect source for {@version.version}
              </:text>
            </.package_resource>
          </div>
        </div>
      <% else %>
        <div
          class="mt-6 p-3 sm:p-5 flex flex-col items-center"
          {test_attrs(error_state: true)}
        >
          <img src={~p"/images/error-illustration.png"} {test_attrs(error_image: true)} />
          <h3 class="text-primary-text sm:text-[24px] mt-3" {test_attrs(error_title: true)}>
            Failed to load version {@current_version} information.
          </h3>
          <p class="text-secondary-text sm:text-[16px]" {test_attrs(error_message: true)}>
            Please refresh in a bit
          </p>
        </div>
      <% end %>
    </section>
    """
  end

  defp source_url(name, version) do
    "https://preview.hex.pm/preview/#{name}/#{version}"
  end
end
