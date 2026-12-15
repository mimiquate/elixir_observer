defmodule ToolboxWeb.Components.PackageLink do
  use Phoenix.Component
  use ToolboxWeb, :verified_routes

  import ToolboxWeb.CoreComponents, only: [test_attrs: 1]
  import ToolboxWeb.Components.Icons.ChevronIcon

  attr :href, :string, required: true
  attr :text, :string, required: true

  slot :icon, required: true

  def package_link(%{href: href} = assigns) when is_binary(href) do
    ~H"""
    <.link
      class="flex items-center justify-between gap-2 sm:min-w-50 sm:px-4 sm:py-2 sm:whitespace-nowrap text-[12px] leading-[16px] sm:text-[14px] sm:leading-[18px] text-primary-text hover:underline"
      href={@href}
      target="_blank"
      {test_attrs(resource_link: @href)}
    >
      <span class="flex items-center gap-2">
        {render_slot(@icon)}
        <span>{@text}</span>
      </span>
      <.chevron_icon class="w-5 sm:w-6 shrink-0 fill-secondary-text" />
    </.link>
    """
  end

  def package_link(assigns) do
    ~H"""
    <span class="flex items-center gap-2 sm:min-w-50 sm:px-4 sm:py-2 sm:whitespace-nowrap text-[12px] leading-[16px] sm:text-[14px] sm:leading-[18px] text-primary-text">
      {render_slot(@icon)}
      <span>no {@text}</span>
    </span>
    """
  end
end
