defmodule ToolboxWeb.Components.ApiKeyModal do
  use ToolboxWeb, :html

  attr :form, Phoenix.HTML.Form, required: true
  attr :created_api_key, Toolbox.ApiKey, default: nil
  attr :token, :string, default: nil

  def api_key_modal(assigns) do
    ~H"""
    <.modal id="api-key-modal" show on_cancel={JS.push("close_api_key_modal")}>
      <%= if @token do %>
        <h2
          id="api-key-modal-title"
          class="text-[32px] leading-[39px] text-primary-text font-semibold"
        >
          API Key Created
        </h2>
        <p class="mt-6 text-[14px] leading-[17px] text-secondary-text">
          Please copy it now and write it down somewhere safe. You will not be able to see it again.
        </p>

        <div class="mt-6 p-5 rounded-lg border border-stroke bg-surface-alt">
          <p class="text-[18px] leading-[22px] font-medium text-primary-text">API key</p>

          <div class="mt-3 flex items-center gap-3">
            <div
              id="created-api-key"
              class="grow min-w-0 h-9 overflow-x-auto whitespace-nowrap select-all px-3 py-2 rounded-md outline-[0.5px] -outline-offset-[0.5px] outline-divider bg-lightest-violet text-[14px] leading-[17px] text-accent"
              {test_attrs(created_api_key: true)}
            >
              {@token}
            </div>

            <.button
              type="button"
              rounded="rounded-md"
              class="cursor-pointer leading-[19px]"
              phx-click={
                JS.dispatch("toolbox:clipboard", to: "#created-api-key")
                |> JS.hide(to: "#copy-label")
                |> JS.show(to: "#copied-label")
              }
            >
              <span id="copy-label">Copy</span>
              <span id="copied-label" class="hidden">Copied</span>
            </.button>
          </div>
        </div>

        <h3 class="mt-6 text-[18px] leading-[22px] font-medium text-primary-text">Key details</h3>
        <div class="mt-3 grid grid-cols-[6rem_minmax(0,1fr)] gap-3 text-[14px] leading-[17px]">
          <span class="text-secondary-text">Name</span>
          <span class="text-secondary-text break-words">{@created_api_key.name}</span>

          <%= if @created_api_key.description do %>
            <span class="text-secondary-text">Description</span>
            <span class="text-secondary-text break-words">{@created_api_key.description}</span>
          <% end %>

          <span class="text-secondary-text">Expiration</span>
          <span class="text-secondary-text">Never</span>
        </div>

        <div class="mt-3 flex justify-end">
          <.button
            type="button"
            rounded="rounded-md"
            class="cursor-pointer leading-[19px]"
            phx-click={JS.exec("data-cancel", to: "#api-key-modal")}
          >
            Done
          </.button>
        </div>
      <% else %>
        <h2
          id="api-key-modal-title"
          class="text-[32px] leading-[39px] text-primary-text font-semibold"
        >
          API Keys
        </h2>
        <p class="mt-8 text-[14px] leading-[17px] text-secondary-text">
          Generate and manage API keys to connect Observer with external tools and AI assistants.
        </p>

        <.simple_form
          id="api-key-form"
          for={@form}
          phx-submit="create_api_key"
        >
          <.input
            field={@form[:name]}
            label="Name"
            placeholder="e.g. Claude Desktop"
            hint="A short, descriptive name to identify this key."
          />
          <.input
            field={@form[:description]}
            type="textarea"
            label="Description"
            optional
            placeholder="e.g. Used for Claude Desktop integration."
            hint="Add a note to remember what this key is used for."
          />

          <:actions>
            <button
              type="button"
              class="cursor-pointer px-5 py-2 rounded-md text-[16px] leading-[19px] font-medium text-accent hover:text-medium-violet"
              phx-click={JS.exec("data-cancel", to: "#api-key-modal")}
            >
              Cancel
            </button>
            <.button rounded="rounded-md" class="cursor-pointer leading-[19px]">
              Create API key
            </.button>
          </:actions>
        </.simple_form>
      <% end %>
    </.modal>
    """
  end
end
