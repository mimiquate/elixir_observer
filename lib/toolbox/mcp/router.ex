defmodule Toolbox.MCP.Router do
  import Plug.Conn, only: [get_req_header: 2]

  alias Toolbox.ApiKeys
  alias Phantom.Session

  @moduledoc """
  Elixir Observer has Hex and GitHub data about Elixir packages, to help
  agents decide which packages to use or stop using. Observer reports the
  data; the agent draws the conclusion.
  """

  use Phantom.Router,
    name: "Elixir Observer",
    instructions: @moduledoc,
    secret_key_base: {ToolboxWeb.Endpoint, :config, [:secret_key_base]},
    request_state_salt: "toolbox mcp request_state v1"

  @impl true
  def connect(session, conn) do
    auth_result = conn |> get_req_header("authorization") |> authenticate()

    case auth_result do
      {:ok, user} ->
        {:ok,
         session
         |> Session.assign(:current_user, user)}

      :error ->
        {:unauthorized, "Bearer"}
    end
  end

  defp authenticate(["Bearer " <> token]), do: ApiKeys.authenticate(token)
  defp authenticate(_header), do: :error

  @description """
  Returns the Hex and GitHub data Elixir Observer has for 1 to 10 packages,
  given their exact Hex names, to help you evaluate their adoption, maintenance,
  and overall project health. Observer does not give a verdict; draw your own
  conclusion.

  - Entries follow the order of the requested names. A name that does not
    exist on Elixir Observer gets `error: "not_found"` instead of data.
  - Dates are absolute ISO 8601 UTC. `null` means Observer has no data.
  - The data is a stored copy, not live. `hex_synced_at`, `github.synced_at` and
    `owners_synced_at` say when each part was last fetched; anything published
    or changed after that is missing.
  - `recent_downloads` is the Hex download count of the last 90 days.
  - `latest_release_by_date` is the most recently published release, which can be a
    prerelease or a fix to an older version line, not necessarily the highest
    version.
  - In `github.activity`, the `*_created_last_year` fields only cover issues and
    pull requests created in the last year, by their current state. Older ones
    are left out, so the open counts are not the whole open backlog.
    `latest_merged_prs_created_last_year` has up to 5, most recently created
    first; an empty list does not mean that nothing was ever merged.
  - `last_tag_behind_by` is the number of commits since `last_tag`; it only
    says how much is unreleased when `last_tag` (without a leading "v") is
    `latest_stable_version`.
  - `owners` is empty and `owners_synced_at` is `null` when the owners were
    never synced.
  """
  tool :get_packages, Toolbox.MCP.Tools, read_only: true do
    field :names, {:array, :string},
      required: true,
      min_length: 1,
      max_length: 10,
      description: "Exact Hex package names, 1 to 10"
  end
end
