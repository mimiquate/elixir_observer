defmodule ToolboxWeb.Components.VersionDownloadsChart do
  use ToolboxWeb, :html

  @bar_color "bg-accent"
  @other_color "bg-light-violet"

  attr :class, :string, default: ""
  attr :version_downloads, :any, default: nil
  attr :recent_downloads, :integer, default: 0
  attr :visible_count, :integer, required: true
  attr :failed?, :boolean, default: false

  def version_downloads_chart(assigns) do
    version_downloads = assigns.version_downloads || []

    rows =
      version_downloads
      |> Enum.take(assigns.visible_count)
      |> rows(assigns.recent_downloads)

    assigns =
      assign(assigns,
        rows: rows,
        has_more?: assigns.visible_count < length(version_downloads),
        others_left?: Enum.any?(rows, &(&1.label == "Others"))
      )

    ~H"""
    <div class={@class} {test_attrs(version_downloads_chart: true)}>
      <%= cond do %>
        <% @failed? -> %>
          <div
            class="flex flex-col items-center justify-center py-10 gap-3"
            {test_attrs(version_downloads_failed: true)}
          >
            <p class="text-[14px] text-secondary-text text-center">
              Couldn't load the version downloads.
            </p>
            <button
              type="button"
              phx-click="expand_version_downloads"
              class="text-[14px] text-accent hover:underline"
            >
              Try again
            </button>
          </div>
        <% is_nil(@version_downloads) -> %>
          <div
            class="flex flex-col items-center justify-center py-10"
            {test_attrs(version_downloads_loading: true)}
          >
            <img
              src={~p"/images/spinner.svg"}
              class="w-10 h-10 animate-[spin_2s_linear_infinite]"
              alt=""
            />
            <p class="mt-4 text-[14px] text-secondary-text text-center">
              Loading visualizations for the latest version downloads. <br />
              This may take a few seconds.
            </p>
          </div>
        <% @rows == [] -> %>
          <p class="text-[14px] text-secondary-text" {test_attrs(version_downloads_empty: true)}>
            Not enough recent download data to break this down by version.
          </p>
        <% true -> %>
          <ul {test_attrs(version_downloads_list: true)}>
            <li
              :for={row <- @rows}
              class="flex items-center gap-3 py-2"
              {test_attrs(version_downloads_row: row.label)}
            >
              <span class="w-16 shrink-0 text-[14px] text-primary-text truncate">
                {row.label}
              </span>
              <div class="flex-1 h-4 sm:h-6 flex items-center bg-surface rounded-full overflow-hidden">
                <div
                  class={["h-4 sm:h-6 min-w-[4px]", row.color_class]}
                  style={"width: #{row.percent}%"}
                >
                </div>
              </div>

              <span class="w-16 shrink-0 text-[14px] text-secondary-text text-right tabular-nums">
                {humanized_number(row.downloads)}
              </span>
            </li>
          </ul>

          <div class="flex justify-center pt-2">
            <button
              :if={@has_more? and @others_left?}
              type="button"
              phx-click="show_more_version_downloads"
              class="text-[14px] text-accent hover:underline py-2"
              {test_attrs(version_downloads_show_more: true)}
            >
              Show more
            </button>
          </div>
      <% end %>
    </div>
    """
  end

  defp rows([], _recent_downloads), do: []

  defp rows(version_downloads, recent_downloads) do
    fetched_sum = Enum.sum_by(version_downloads, & &1.downloads)
    denominator = max(recent_downloads, fetched_sum)

    version_rows =
      Enum.map(version_downloads, fn v ->
        %{
          label: v.version,
          downloads: v.downloads,
          percent: share(v.downloads, denominator) * 100,
          color_class: @bar_color
        }
      end)

    other_downloads = max(denominator - fetched_sum, 0)

    if other_downloads > 0 do
      version_rows ++
        [
          %{
            label: "Others",
            downloads: other_downloads,
            percent: share(other_downloads, denominator) * 100,
            color_class: @other_color
          }
        ]
    else
      version_rows
    end
  end

  defp share(_downloads, 0), do: 0.0
  defp share(downloads, denominator), do: downloads / denominator
end
