defmodule Toolbox.MCP.PackageDataTest do
  use Toolbox.DataCase, async: true

  alias Toolbox.MCP.PackageData
  alias Toolbox.Packages

  setup do
    {:ok, package} =
      create(:package, name: "bandit", category: Toolbox.Category.find_by_name("HTTP Server"))

    {:ok, _} =
      create(:hexpm_snapshot,
        package_id: package.id,
        data: %{
          "docs_html_url" => "https://hexdocs.pm/bandit/",
          "meta" => %{"links" => %{}, "licenses" => ["Apache-2.0"]},
          "downloads" => %{"recent" => 1000},
          "releases" => [
            %{"version" => "1.7.0", "inserted_at" => "2025-05-29T16:57:22.358745Z"},
            %{"version" => "1.6.11", "inserted_at" => "2025-03-31T15:51:08.854619Z"}
          ],
          "retirements" => %{},
          "inserted_at" => "2020-11-05T17:11:46.440731Z",
          "latest_stable_version" => "1.7.0"
        }
      )

    {:ok, _} =
      Packages.upsert_github_snapshot(%{
        package_id: package.id,
        data: %{
          "full_name" => "mtrudel/bandit",
          "stargazers_count" => 1500,
          "archived" => false,
          "pushed_at" => "2026-11-28T09:30:00Z",
          "has_changelog" => true
        },
        activity: %{
          open_issue_count: 10,
          closed_issue_count: 200,
          open_pr_count: 2,
          merged_pr_count: 150,
          last_tag: "1.7.0",
          last_tag_behind_by: 3,
          pull_requests: [
            %{
              permalink: "https://github.com/mtrudel/bandit/pull/1",
              created_at: ~U[2026-11-01 10:00:00Z],
              title: "Fix a bug",
              merged_at: ~U[2026-11-10 12:00:00Z],
              merged_by_login: "mtrudel"
            }
          ]
        }
      })

    {:ok, _} =
      Packages.update_package_owners(package, %{
        hexpm_owners_sync_at: ~U[2026-11-20 08:00:00Z],
        hexpm_owners: [%{email: "owner@example.com", username: "owner"}]
      })

    %{package: Packages.get_package_by_name("bandit")}
  end

  describe "build/1" do
    test "builds the full data for a package with Hex and GitHub data", %{package: package} do
      package = put_in(package.latest_hexpm_snapshot.inserted_at, ~U[2026-12-13 04:00:00Z])
      package = put_in(package.latest_github_snapshot.updated_at, ~U[2026-12-13 06:00:00Z])

      assert PackageData.build(package) == %{
               name: "bandit",
               description: "A pure Elixir HTTP server",
               licenses: ["Apache-2.0"],
               category: "HTTP Server",
               owners: ["owner"],
               owners_synced_at: "2026-11-20T08:00:00Z",
               github_repo: "mtrudel/bandit",
               has_docs: true,
               has_changelog: true,
               latest_stable_version: "1.7.0",
               latest_release_by_date: %{
                 version: "1.7.0",
                 released_at: "2025-05-29T16:57:22.358745Z"
               },
               first_released_at: "2020-11-05T17:11:46.440731Z",
               all_versions_retired: false,
               latest_stable_version_retired: false,
               recent_downloads: 1000,
               hex_synced_at: "2026-12-13T04:00:00Z",
               github: %{
                 stars: 1500,
                 archived: false,
                 pushed_at: "2026-11-28T09:30:00Z",
                 synced_at: "2026-12-13T06:00:00Z",
                 activity: %{
                   open_issues_created_last_year: 10,
                   closed_issues_created_last_year: 200,
                   open_prs_created_last_year: 2,
                   merged_prs_created_last_year: 150,
                   last_tag: "1.7.0",
                   last_tag_behind_by: 3,
                   latest_merged_prs_created_last_year: [
                     %{
                       title: "Fix a bug",
                       merged_at: "2026-11-10T12:00:00Z",
                       merged_by: "mtrudel"
                     }
                   ]
                 }
               }
             }
    end

    test "owners are empty when never synced", %{package: package} do
      data = PackageData.build(%{package | hexpm_owners: [], hexpm_owners_sync_at: nil})

      assert data.owners == []
      assert data.owners_synced_at == nil
    end

    test "Hex fields are nil without a Hex snapshot", %{package: package} do
      data = PackageData.build(%{package | latest_hexpm_snapshot: nil})

      assert data.licenses == nil
      assert data.latest_stable_version == nil
      assert data.latest_release_by_date == nil
      assert data.first_released_at == nil
      assert data.all_versions_retired == nil
      assert data.latest_stable_version_retired == nil
      assert data.recent_downloads == nil
      assert data.hex_synced_at == nil
      assert data.has_docs == nil
    end

    test "github is nil without a GitHub snapshot", %{package: package} do
      data = PackageData.build(%{package | latest_github_snapshot: nil})

      assert data.github_repo == nil
      assert data.github == nil
    end

    test "activity is nil when the GitHub snapshot has none", %{package: package} do
      data = PackageData.build(put_in(package.latest_github_snapshot.activity, nil))

      assert data.github.activity == nil
    end

    test "package without a stable release", %{package: package} do
      package =
        change_hex_data(package, %{
          "releases" => [%{"version" => "1.0.0-rc1", "inserted_at" => "2024-01-10T10:00:00Z"}],
          "latest_stable_version" => nil
        })

      data = PackageData.build(package)

      assert data.latest_release_by_date.version == "1.0.0-rc1"
      assert data.latest_stable_version_retired == false
    end

    test "latest_release_by_date is the most recently published release", %{package: package} do
      package =
        change_hex_data(package, %{
          "releases" => [
            %{"version" => "2.0.0-rc.1", "inserted_at" => "2024-01-10T10:00:00Z"},
            %{"version" => "1.7.1", "inserted_at" => "2025-06-01T10:00:00Z"}
          ]
        })

      assert PackageData.build(package).latest_release_by_date == %{
               version: "1.7.1",
               released_at: "2025-06-01T10:00:00Z"
             }
    end

    test "flags a retired latest stable version", %{package: package} do
      package = change_hex_data(package, %{"retirements" => %{"1.7.0" => %{}}})

      data = PackageData.build(package)

      assert data.latest_stable_version_retired == true
      assert data.all_versions_retired == false
    end

    test "flags when all versions are retired", %{package: package} do
      package = change_hex_data(package, %{"retirements" => %{"1.7.0" => %{}, "1.6.11" => %{}}})

      assert PackageData.build(package).all_versions_retired == true
    end

    test "has_changelog is true with a Hex changelog link", %{package: package} do
      package =
        package
        |> change_hex_data(%{"meta" => %{"links" => %{"Changelog" => "https://example.com"}}})
        |> change_github_data(%{"has_changelog" => false})

      assert PackageData.build(package).has_changelog == true
    end

    test "has_changelog is true with a CHANGELOG.md on GitHub", %{package: package} do
      assert PackageData.build(package).has_changelog == true
    end

    test "has_changelog is false without either", %{package: package} do
      package = change_github_data(package, %{"has_changelog" => false})

      assert PackageData.build(package).has_changelog == false
    end

    test "has_docs is false when Hex has no docs", %{package: package} do
      package = change_hex_data(package, %{"docs_html_url" => nil})

      assert PackageData.build(package).has_docs == false
    end
  end

  describe "build_all/2" do
    test "keeps the requested order and marks unknown names" do
      {:ok, _} = create(:package, name: "plug")
      packages = Packages.get_packages_with_snapshots_by_name(["bandit", "plug"])

      assert [
               %{name: "plug"},
               %{name: "missing", error: "not_found"},
               %{name: "bandit"}
             ] = PackageData.build_all(packages, ["plug", "missing", "bandit"])
    end
  end

  defp change_hex_data(package, changes) do
    update_in(package.latest_hexpm_snapshot.data, &Map.merge(&1, changes))
  end

  defp change_github_data(package, changes) do
    update_in(package.latest_github_snapshot.data, &Map.merge(&1, changes))
  end
end
