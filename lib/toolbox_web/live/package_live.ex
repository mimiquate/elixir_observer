defmodule ToolboxWeb.PackageLive do
  use ToolboxWeb, :live_view

  require Logger

  import ToolboxWeb.Components.StatsCard
  import ToolboxWeb.Components.PackageLink
  import ToolboxWeb.Components.PackageActivity, only: [package_activity: 1]
  import ToolboxWeb.Components.PackageVersion, only: [package_version: 1]
  import ToolboxWeb.Components.CommunityResources, only: [community_resources: 1]
  import ToolboxWeb.Components.ErrorBanner, only: [error_banner: 1]

  import ToolboxWeb.Components.VersionDownloadsChart,
    only: [version_downloads_chart: 1]

  import ToolboxWeb.Components.UnreleasedActivityStatsCard,
    only: [unreleased_activity_stats_card: 1]

  import ToolboxWeb.Components.Icons.StarIcon
  import ToolboxWeb.Components.Icons.DownloadIcon
  import ToolboxWeb.Components.Icons.CalendarIcon
  import ToolboxWeb.Components.Icons.ChevronIcon
  import ToolboxWeb.Components.Icons.GithubIcon
  import ToolboxWeb.Components.Icons.HexIcon
  import ToolboxWeb.Components.Icons.DocIcon
  import ToolboxWeb.Components.Icons.ChangelogIcon
  import ToolboxWeb.Components.Icons.PathIcon
  import ToolboxWeb.Components.Icons.BookmarkIcon
  import ToolboxWeb.Components.Icons.ChartIcon

  alias ToolboxWeb.Components.PackageOwners

  @version_downloads_page_size 5

  defmodule HexpmVersionNotFoundError do
    defexception [:message, plug_status: 404]
  end

  def mount(%{"name" => name}, _session, socket) do
    Logger.metadata(
      tower: %{
        package_name: name,
        user_agent: get_connect_info(socket, :user_agent)
      }
    )

    package = Toolbox.Packages.get_package_by_name!(name)

    github =
      if s = package.latest_github_snapshot do
        %{
          data: s.data,
          activity: s.activity,
          sync_at: s.updated_at
        }
      else
        %{
          data: nil,
          activity: nil,
          sync_at: nil
        }
      end

    hexpm_data = package.latest_hexpm_snapshot.data
    versions = versions(hexpm_data)

    if connected?(socket) do
      Phoenix.PubSub.subscribe(Toolbox.PubSub, "package_live:#{name}")
      update_owners_if_outdated(package)
      update_latest_stable_version_data_if_outdated(package)
      update_activity_if_outdated(package, github.sync_at)
    end

    related_packages =
      package.category
      |> Toolbox.Packages.list_packages_from_category(5)
      |> Enum.reject(&(&1.name == name))
      |> Enum.slice(0, 4)

    related_packages_count = Toolbox.Packages.category_count(package.category) - 1

    community_resources =
      Toolbox.Packages.community_resources_for(package)

    current_user = socket.assigns.current_user

    is_following =
      if current_user do
        Toolbox.Users.following_package?(current_user.id, package.id)
      else
        false
      end

    {
      :ok,
      assign(
        socket,
        page_title: package.name,
        search_term: "",
        related_packages: related_packages,
        related_packages_count: related_packages_count,
        version_downloads: nil,
        version_downloads_recent: 0,
        version_downloads_visible_count: @version_downloads_page_size,
        version_downloads_failed?: false,
        package: %{
          id: package.id,
          name: package.name,
          category: package.category,
          description: package.description,
          owners_sync_at: package.hexpm_owners_sync_at,
          owners: package.hexpm_owners,
          recent_downloads: hexpm_data["downloads"]["recent"],
          versions: versions,
          latest_version_at: hd(hexpm_data["releases"])["inserted_at"],
          latest_stable_version: hexpm_data["latest_stable_version"],
          latest_stable_version_data: package.hexpm_latest_stable_version_data,
          html_url: hexpm_data["html_url"],
          changelog_url: changelog_url(hexpm_data, github.data),
          docs_html_url: hexpm_data["docs_html_url"],
          hexpm_created_at: hexpm_data["inserted_at"],
          github_repo_url: github.data["html_url"],
          github_fullname: github.data["full_name"],
          stargazers_count: github.data["stargazers_count"],
          activity: github.activity,
          github_sync_at: github.sync_at,
          is_following: is_following,
          community_resources: community_resources
        }
      )
    }
  end

  def handle_params(params, _uri, socket) do
    package = socket.assigns.package
    versions = Enum.map(package.versions, & &1.version)
    version = params["version"] || package.latest_stable_version || List.first(versions)

    if version not in versions do
      raise HexpmVersionNotFoundError, "#{version} not found for #{package.name}"
    end

    version_data = version(package, version)

    requirements_description = requirements_description(version_data)

    {:noreply,
     assign(socket, %{
       current_version: version,
       requirements_description: requirements_description,
       version: version_data
     })}
  end

  def handle_event(
        "version-change",
        %{"version" => version},
        %{assigns: %{package: %{name: name, latest_stable_version: lsv}}} = socket
      ) do
    if version == lsv do
      {:noreply, push_patch(socket, to: ~p"/packages/#{name}")}
    else
      {:noreply, push_patch(socket, to: ~p"/packages/#{name}/#{version}")}
    end
  end

  def handle_event("follow", _params, %{assigns: %{current_user: nil}} = socket) do
    {:noreply, socket |> redirect(to: ~p"/auth/github")}
  end

  def handle_event(
        "follow",
        _params,
        %{assigns: %{current_user: %{id: user_id}, package: %{id: package_id}}} = socket
      ) do
    {:ok, _} = Toolbox.Users.follow_package(user_id, package_id)

    p = %{socket.assigns.package | is_following: true}
    {:noreply, assign(socket, package: p)}
  end

  def handle_event(
        "unfollow",
        _params,
        %{assigns: %{current_user: %{id: user_id}, package: %{id: package_id}}} = socket
      ) do
    {:ok, _} = Toolbox.Users.unfollow_package(user_id, package_id)

    p = %{socket.assigns.package | is_following: false}
    {:noreply, assign(socket, package: p)}
  end

  def handle_event("expand_version_downloads", _params, socket) do
    cond do
      nothing_to_chart?(socket) ->
        {:noreply, assign(socket, version_downloads: [])}

      is_nil(socket.assigns.version_downloads) ->
        {:noreply, load_version_downloads(socket)}

      true ->
        {:noreply, socket}
    end
  end

  def handle_event("show_more_version_downloads", _params, socket) do
    {:noreply,
     update(socket, :version_downloads_visible_count, &(&1 + @version_downloads_page_size))}
  end

  def handle_info(%{action: :refresh_owners, owners: owners, owners_sync_at: sync_at}, socket) do
    p = %{socket.assigns.package | owners: owners, owners_sync_at: sync_at}

    {:noreply, assign(socket, package: p)}
  end

  def handle_info(
        %{action: :refresh_latest_stable_version, latest_stable_version_data: data},
        socket
      ) do
    p = %{socket.assigns.package | latest_stable_version_data: data}
    requirements_description = requirements_description(data)

    {:noreply,
     assign(socket, package: p, version: data, requirements_description: requirements_description)}
  end

  def handle_info(%{action: :refresh_activity, activity: activity}, socket) do
    p = %{socket.assigns.package | activity: activity}

    {:noreply, assign(socket, package: p)}
  end

  def update_owners_if_outdated(package) do
    sync_at = package.hexpm_owners_sync_at

    if !sync_at or DateTime.before?(DateTime.add(sync_at, 7, :day), DateTime.utc_now()) do
      %{action: :get_package_owners, name: package.name}
      |> Toolbox.Workers.HexpmWorker.new()
      |> Oban.insert()
    end
  end

  def update_latest_stable_version_data_if_outdated(package) do
    latest_stable_version = package.latest_hexpm_snapshot.data["latest_stable_version"]
    latest_stable_version_data = package.hexpm_latest_stable_version_data

    if is_binary(latest_stable_version) and
         (!latest_stable_version_data or
            latest_stable_version_data.version != latest_stable_version) do
      %{action: :get_latest_stable_version, name: package.name, version: latest_stable_version}
      |> Toolbox.Workers.HexpmWorker.new()
      |> Oban.insert()
    end
  end

  def update_activity_if_outdated(package, sync_at) do
    if !sync_at or DateTime.before?(DateTime.add(sync_at, 1, :hour), DateTime.utc_now()) do
      %{action: :get_activity, name: package.name}
      |> Toolbox.Workers.SCMWorker.new()
      |> Oban.insert()
    end
  end

  defp nothing_to_chart?(socket) do
    (socket.assigns.package.recent_downloads || 0) <= 0
  end

  defp load_version_downloads(socket) do
    name = socket.assigns.package.name

    case Toolbox.Hexpm.get_cached_package(name) do
      {:ok, %{status: 200, body: package_data}} ->
        assign(socket,
          version_downloads: version_downloads(package_data["releases"]),
          version_downloads_recent: get_in(package_data, ["downloads", "recent"]) || 0,
          version_downloads_failed?: false
        )

      {:ok, %{status: status}} when status in [400, 404] ->
        Logger.warning("Unable to fetch hexpm release downloads for #{name}")

        assign(socket, version_downloads: [], version_downloads_failed?: false)

      {:ok, %{status: status}} when status == 429 or status in 500..599 ->
        Logger.warning(
          "failed to fetch hexpm release downloads for #{name} with status #{status}"
        )

        assign(socket, version_downloads_failed?: true)

      {:error, reason} ->
        Logger.warning("failed to fetch hexpm release downloads for #{name}: #{inspect(reason)}")

        assign(socket, version_downloads_failed?: true)
    end
  end

  defp version_downloads(releases) do
    releases
    |> Enum.filter(&stable?/1)
    |> Enum.map(fn release ->
      # hexpm omits "recent" when the release had no downloads in the last 90 days
      %{version: release["version"], downloads: get_in(release, ["downloads", "recent"]) || 0}
    end)
  end

  defp stable?(release) do
    match?({:ok, %Version{pre: []}}, Version.parse(release["version"]))
  end

  defp versions(hexpm_data) do
    hexpm_data["releases"]
    |> Enum.map(fn release ->
      version = release["version"]

      %{
        version: version,
        is_retired?: !!hexpm_data["retirements"][version]
      }
    end)
  end

  defp version(%{latest_stable_version_data: nil}, _version) do
    nil
  end

  defp version(%{latest_stable_version_data: %{version: version} = lsvd}, version) do
    lsvd
  end

  defp version(%{name: name}, version) do
    case Toolbox.Hexpm.get_package_version(name, version) do
      {:ok, %{status: 200, body: version_data}} ->
        attrs =
          version_data
          |> Toolbox.Package.HexpmVersion.build_version_from_api_response()

        {:ok, data} =
          Toolbox.Package.HexpmVersion.changeset(
            %Toolbox.Package.HexpmVersion{},
            attrs
          )
          |> Ecto.Changeset.apply_action(:insert)

        data

      {:ok, %{status: status}} when status in [400, 404, 429] ->
        Logger.warning("Unable to fetch hexpm version for #{name} version #{version}")

        nil
    end
  end

  defp requirements_description(nil), do: %{}

  defp requirements_description(version_data) do
    (version_data.required ++ version_data.optional)
    |> Enum.map(fn %{name: name} -> name end)
    |> Toolbox.Packages.get_packages_by_name()
    |> Enum.into(%{}, fn p -> {p.name, p.description} end)
  end

  defp changelog_url(hexpm_data, github_data) do
    links = hexpm_data["meta"]["links"]

    hex_changelog_url = links["Changelog"] || links["CHANGELOG"]

    cond do
      is_binary(hex_changelog_url) ->
        hex_changelog_url

      github_data["has_changelog"] ->
        "#{github_data["html_url"]}/blob/-/CHANGELOG.md"

      true ->
        nil
    end
  end
end
