defmodule ToolboxWeb.Components.ApiKeyList do
  use ToolboxWeb, :html

  attr :api_keys, :list, required: true

  def api_key_list(assigns) do
    ~H"""
    <ul {test_attrs(api_keys_list: true)}>
      <li
        :for={api_key <- @api_keys}
        class="mt-8 p-5 flex flex-col md:flex-row md:justify-between bg-surface rounded-lg border border-stroke"
        {test_attrs(api_key_item: api_key.id)}
      >
        <div class="min-w-0">
          <div class="flex items-start">
            <span class="min-w-0 break-words text-[16px] sm:text-[18px] leading-[22px] font-medium text-primary-text">
              {api_key.name}
            </span>

            <span
              class={[
                "ml-3 text-[16px] leading-[19px] px-5 py-1 rounded-full",
                api_key.last_used_at && "bg-chip-bg-exact-match text-info-50",
                !api_key.last_used_at &&
                  "outline-[0.5px] -outline-offset-[0.5px] outline-stroke text-text-secondary-button bg-chip-bg"
              ]}
              {test_attrs(api_key_status: true)}
            >
              {if api_key.last_used_at, do: "Active", else: "Unused"}
            </span>
          </div>

          <p class="mt-3 font-mono text-[16px] text-secondary-text" {test_attrs(api_key_masked: true)}>
            {masked_key(api_key)}
          </p>

          <p
            :if={api_key.description}
            class="mt-3 text-[14px] leading-[17px] text-secondary-text break-words"
            {test_attrs(api_key_description: true)}
          >
            {api_key.description}
          </p>

          <div class="mt-3 flex flex-col gap-1 sm:flex-row sm:gap-3 text-[14px] leading-[17px] text-primary-text">
            <span {test_attrs(api_key_created_at: true)}>
              Created: {humanized_datetime(api_key.inserted_at, with_day: true)}
            </span>
            <span {test_attrs(api_key_last_used: true)}>
              Last used: {last_used_label(api_key.last_used_at)}
            </span>
          </div>
        </div>

        <div class="mt-4 md:mt-0 md:ml-8">
          <button
            type="button"
            class="cursor-pointer w-28 px-5 py-2 rounded-md text-[16px] leading-[19px] font-medium text-accent hover:text-medium-violet"
            phx-click="open_revoke_api_key_modal"
            phx-value-id={api_key.id}
            {test_attrs(revoke_api_key: api_key.id)}
          >
            Revoke
          </button>
        </div>
      </li>
    </ul>
    """
  end

  # The dot count is fixed so it does not reveal the key's length
  defp masked_key(api_key) do
    "obs_" <> api_key.key_first_chars <> String.duplicate("•", 9) <> api_key.key_last_chars
  end

  defp last_used_label(nil), do: "Never"

  defp last_used_label(last_used_at) do
    case relative_datetime(last_used_at) do
      {nil, label} -> label
      {number, label} -> "#{number} #{label}"
    end
  end
end
