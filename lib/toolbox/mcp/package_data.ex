defmodule Toolbox.MCP.PackageData do
  @moduledoc """
  Builds the data the MCP returns for the requested packages, to help an
  agent decide whether to use them. Dates are ISO 8601 strings and missing
  data is `nil`, never an omitted key.
  """

  alias Toolbox.Package

  @doc """
  Builds one entry per requested name, in the same order, from the packages
  found for those names. Names without a package get `error: "not_found"`.
  """
  def build_all(packages, names) do
    found = Map.new(packages, &{&1.name, &1})

    Enum.map(names, fn name ->
      case Map.fetch(found, name) do
        {:ok, package} -> build(package)
        :error -> %{name: name, error: "not_found"}
      end
    end)
  end

  def build(%Package{} = package) do
    hex_data = snapshot_data(package.latest_hexpm_snapshot)
    github_data = snapshot_data(package.latest_github_snapshot)

    %{
      name: package.name,
      description: package.description,
      licenses: get_in(hex_data, ["meta", "licenses"]),
      category: package.category && package.category.name,
      owners: Enum.map(package.hexpm_owners, & &1.username),
      owners_synced_at: to_iso8601(package.hexpm_owners_sync_at),
      github_repo: github_data["full_name"],
      has_docs: has_docs(hex_data),
      has_changelog: has_changelog(hex_data, github_data),
      latest_stable_version: hex_data["latest_stable_version"],
      latest_release_by_date: latest_release_by_date(hex_data),
      first_released_at: hex_data["inserted_at"],
      all_versions_retired: all_versions_retired(hex_data),
      latest_stable_version_retired: latest_stable_version_retired(hex_data),
      recent_downloads: get_in(hex_data, ["downloads", "recent"]),
      hex_synced_at: hex_synced_at(package.latest_hexpm_snapshot),
      github: github(package.latest_github_snapshot)
    }
  end

  defp snapshot_data(nil), do: nil
  defp snapshot_data(snapshot), do: snapshot.data

  # Every Hex sync inserts a new snapshot.
  defp hex_synced_at(nil), do: nil
  defp hex_synced_at(snapshot), do: to_iso8601(snapshot.inserted_at)

  # Hex sorts releases by version, so the first one is not always the most
  # recently published (e.g. an old release candidate of a higher version).
  defp latest_release_by_date(%{"releases" => [_ | _] = releases}) do
    release = Enum.max_by(releases, & &1["inserted_at"])

    %{version: release["version"], released_at: release["inserted_at"]}
  end

  defp latest_release_by_date(_hex), do: nil

  defp all_versions_retired(%{"releases" => releases, "retirements" => retirements}) do
    Enum.all?(releases, &Map.has_key?(retirements, &1["version"]))
  end

  defp all_versions_retired(_hex), do: nil

  defp latest_stable_version_retired(%{"latest_stable_version" => nil}), do: false

  defp latest_stable_version_retired(%{"latest_stable_version" => version} = hex_data) do
    Map.has_key?(hex_data["retirements"], version)
  end

  defp latest_stable_version_retired(_hex), do: nil

  defp has_docs(nil), do: nil
  defp has_docs(hex_data), do: is_binary(hex_data["docs_html_url"])

  defp has_changelog(nil, nil), do: nil

  defp has_changelog(hex_data, github_data) do
    links = get_in(hex_data, ["meta", "links"]) || %{}

    is_binary(links["Changelog"] || links["CHANGELOG"]) or github_data["has_changelog"] == true
  end

  defp github(nil), do: nil

  defp github(snapshot) do
    %{
      stars: snapshot.data["stargazers_count"],
      archived: snapshot.data["archived"],
      pushed_at: snapshot.data["pushed_at"],
      # Every GitHub sync updates the same snapshot.
      synced_at: to_iso8601(snapshot.updated_at),
      activity: activity(snapshot.activity)
    }
  end

  defp activity(nil), do: nil

  defp activity(activity) do
    %{
      open_issues_created_last_year: activity.open_issue_count,
      closed_issues_created_last_year: activity.closed_issue_count,
      open_prs_created_last_year: activity.open_pr_count,
      merged_prs_created_last_year: activity.merged_pr_count,
      last_tag: activity.last_tag,
      last_tag_behind_by: activity.last_tag_behind_by,
      latest_merged_prs_created_last_year: Enum.map(activity.pull_requests, &pull_request/1)
    }
  end

  defp pull_request(pr) do
    %{
      title: pr.title,
      merged_at: to_iso8601(pr.merged_at),
      merged_by: pr.merged_by_login
    }
  end

  defp to_iso8601(nil), do: nil
  defp to_iso8601(datetime), do: DateTime.to_iso8601(datetime)
end
