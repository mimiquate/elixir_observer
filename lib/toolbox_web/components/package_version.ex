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
    <section class="sm:mt-8">
      <div class="flex items-center justify-between mt-8 mb-3 sm:mb-8">
        <h2 class="text-[20px] text-primary-text sm:text-[32px] font-semibold">
          Version {@current_version}
        </h2>

        <.package_version_selector
          versions={@package.versions}
          current_version={@current_version}
          latest_stable_version={@package.latest_stable_version}
          class="sm:hidden"
        />
      </div>

      <%= if @version do %>
        <div class="bg-surface py-6 px-4 border border-stroke rounded-md">
          <div class="flex sm:justify-between">
            <.package_version_selector
              versions={@package.versions}
              current_version={@version.version}
              latest_stable_version={@package.latest_stable_version}
              class="hidden sm:block"
            />

            <div class="mt-3 flex items-center">
              <img
                :if={@version.published_by_email}
                class="w-8 rounded-full"
                src={gravatar_url(@version.published_by_email)}
              />
              <span class="text-[16px] sm:text-[18px] ml-2 text-primary-text">Published</span>
              <span class="text-[16px] sm:text-[18px] ml-2 text-secondary-text">
                {humanized_datetime(@version.published_at)}
              </span>
              <span class="text-[16px] sm:text-[18px] mx-2 text-secondary-text">•</span>
              <.user_link
                :if={@version.published_by_username}
                class="text-[16px] text-primary-text sm:text-[18px]"
                username={@version.published_by_username}
              />
            </div>
          </div>

          <.error_banner
            :if={@version.retirement}
            class="mt-4"
            message={@version.retirement.message}
          >
            Version {@version.version} was retired. Reason: {@version.retirement.reason}
          </.error_banner>

          <div class="mt-6 grid grid-cols-1 order-1 sm:grid-cols-2 gap-4 sm:gap-x-8 sm:gap-y-5">
            <div class="grid-cols-1 bg-surface sm:bg-surface-alt flex items-center px-3 py-2 sm:px-5 sm:py-3 rounded border border-stroke">
              <.elixir_icon class="w-6" />
              <%= if @version.elixir_requirement do %>
                <span class="ml-2 text-[16px] text-primary-text sm:text-[18px]">
                  Elixir Version Requirement {@version.elixir_requirement}
                </span>
              <% else %>
                <span class="ml-2 text-[16px] text-primary-text sm:text-[18px]">
                  No Elixir Version Requirement Specified
                </span>
              <% end %>
            </div>

            <%!-- has_docs can be nil for records saved before this field was added.
                 We treat nil as true to maintain the existing behavior of showing
                 documentation links by default. Only explicitly false values will hide the link. --%>
            <.package_resource
              href={
                @package.docs_html_url && @version.has_docs != false &&
                  @package.docs_html_url <> @version.version
              }
              class="h-fit order-2"
            >
              <:icon>
                <.doc_icon class="w-6" />
              </:icon>
              <:text>
                {if @package.docs_html_url && @version.has_docs != false,
                  do: "Documentation for #{@version.version}",
                  else: "No documentation for #{@version.version}"}
              </:text>
            </.package_resource>

            <div class="h-fit dark:bg-surface sm:dark:bg-surface-alt px-3 py-2 sm:px-5 sm:py-3 rounded md:grow border border-stroke sm:col-start-1 sm:row-start-2 sm:row-span-2">
              <div class="flex items-center">
                <.dependencies_icon class="h-6 w-6" />
                <% text_size_class =
                  if Enum.count(@version.required) > 0,
                    do: "text-[20px] sm:text-[24px] font-medium",
                    else: "text-[16px] sm:text-[18px] font-regular" %>
                <h3 class={"ml-2 text-primary-text #{text_size_class}"}>
                  <%= if Enum.count(@version.required) > 0 do %>
                    Dependencies
                  <% else %>
                    This package has no dependencies
                  <% end %>
                </h3>
                <span
                  :if={Enum.count(@version.required) > 0}
                  class="ml-2 text-primary-text text-[14px]/[18px] text-center sm:text-[16px] rounded-full bg-surface-alt p-2 w-8 h-8"
                >
                  {Enum.count(@version.required)}
                </span>
              </div>

              <div :if={Enum.count(@version.required) > 0} class="mt-4">
                <div
                  :for={%{name: name, requirement: requirement} <- @version.required}
                  class="pt-1 pb-1 sm:mt-3 px-3 border-b border-divider last:pb-0 last:border-0"
                >
                  <.link
                    navigate={~p"/packages/#{name}"}
                    class="text-primary-text sm:text-[18px] hover:underline"
                  >
                    {name}
                  </.link>
                  <span class="text-[14px] mt-1 sm:text-[16px] text-secondary-text">
                    {requirement}
                  </span>
                  <p class="text-[12px] sm:text-[14px] text-secondary-text">
                    {@requirements_description[name]}
                  </p>
                </div>
              </div>

              <div :if={Enum.count(@version.optional) > 0} class="mt-4 px-3">
                <div
                  class="flex justify-between cursor-pointer"
                  phx-click={
                    JS.toggle(
                      to: "#optional-deps-content",
                      in:
                        {"transition-all ease-out duration-300", "hidden opacity-0 max-h-0",
                         "block opacity-100 max-h-[1000px]"},
                      out:
                        {"transition-all ease-in duration-200", "block opacity-100 max-h-[1000px]",
                         "hidden opacity-0 max-h-0"}
                    )
                    |> JS.toggle_class("rotate-90", to: "#optional-deps-chevron")
                    |> JS.toggle_class("-rotate-90", to: "#optional-deps-chevron")
                  }
                >
                  <h4 class="text-primary-text sm:text-[18px] font-medium">
                    Optional Dependencies
                  </h4>

                  <.chevron_icon
                    id="optional-deps-chevron"
                    class="w-6 rotate-90 transform transition-transform duration-300"
                  />
                </div>

                <p class="mt-2 mb-2 text-[12px] sm:text-[14px] dark:text-secondary-text">
                  Dependencies that are not required by default but can be installed or enable additional features or functionality
                </p>

                <div id="optional-deps-content" class="hidden opacity-0 max-h-0 transition-all">
                  <div
                    :for={%{name: name, requirement: requirement} <- @version.optional}
                    class="pt-1 pb-1 mt-1 border-b border-divider last:pb-0 last:border-0"
                  >
                    <.link navigate={~p"/packages/#{name}"} class="text-primary-text sm:text-[18px]">
                      {name}
                    </.link>
                    <span class="text-[14px] mt-1 sm:text-[16px] text-secondary-text">
                      {requirement}
                    </span>
                    <p class="text-[12px] sm:text-[14px] text-secondary-text">
                      {@requirements_description[name]}
                    </p>
                  </div>
                </div>
              </div>
            </div>

            <div class="order-2 sm:mt-0">
              <.package_resource href={@package.changelog_url} class="h-fit">
                <:icon>
                  <.changelog_icon class="w-6" />
                </:icon>
                <:text>
                  {if @package.changelog_url,
                    do: "Changelog for #{@version.version}",
                    else: "No changelog for #{@version.version}"}
                </:text>
              </.package_resource>

              <.package_resource
                href={source_url(@package.name, @version.version)}
                class="h-fit mt-4"
              >
                <:icon>
                  <.inspect_icon class="w-6" />
                </:icon>
                <:text>
                  Inspect source for {@version.version}
                </:text>
              </.package_resource>
            </div>
          </div>
        </div>
      <% else %>
        <div class="bg-surface rounded py-6 px-4">
          <div class="flex sm:justify-between">
            <.package_version_selector
              versions={@package.versions}
              current_version={@current_version}
              latest_stable_version={@package.latest_stable_version}
              class="hidden sm:block"
            />
          </div>
          <div
            class="p-3 sm:p-5 col-span-2 sm:col-span-3 sm:row-span-2 flex flex-col items-center"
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
        </div>
      <% end %>
    </section>
    """
  end

  defp source_url(name, version) do
    "https://preview.hex.pm/preview/#{name}/#{version}"
  end
end
