defmodule Toolbox.PackagesTest do
  use Toolbox.DataCase, async: true

  alias Toolbox.Category
  alias Toolbox.Packages

  describe "list_packages_not_synced_since/1" do
    test "includes packages whose latest snapshot is older than the given datetime" do
      {:ok, stale_package} = create(:package)
      {:ok, stale_snapshot} = create(:hexpm_snapshot, package_id: stale_package.id)

      one_hour_ago =
        DateTime.utc_now() |> DateTime.add(-1, :hour)

      from(hs in Toolbox.HexpmSnapshot, where: hs.id == ^stale_snapshot.id)
      |> Repo.update_all(set: [inserted_at: one_hour_ago])

      cutoff = DateTime.utc_now()

      {:ok, fresh_package} = create(:package)
      {:ok, _fresh_snapshot} = create(:hexpm_snapshot, package_id: fresh_package.id)

      packages = Packages.list_packages_not_synced_since(cutoff)

      assert %{id: stale_package.id, name: stale_package.name} in packages
      refute Enum.any?(packages, &(&1.id == fresh_package.id))
    end

    test "includes packages with no snapshot at all" do
      {:ok, package} = create(:package)

      packages = Packages.list_packages_not_synced_since(DateTime.utc_now())

      assert %{id: package.id, name: package.name} in packages
    end
  end

  describe "get_packages_with_snapshots_by_name/1" do
    test "returns the requested packages with their latest snapshots preloaded" do
      {:ok, requested} = create(:package)
      {:ok, _not_requested} = create(:package)
      {:ok, _} = create(:hexpm_snapshot, package_id: requested.id)

      {:ok, _} = Packages.upsert_github_snapshot(%{package_id: requested.id, data: %{}})

      assert [package] = Packages.get_packages_with_snapshots_by_name([requested.name])
      assert package.id == requested.id
      assert %Toolbox.HexpmSnapshot.Latest{} = package.latest_hexpm_snapshot
      assert %Toolbox.GithubSnapshot{} = package.latest_github_snapshot
    end
  end

  describe "delete_package/1" do
    test "deletes the package along with its hexpm and github snapshots" do
      {:ok, package} = create(:package)
      {:ok, _hexpm_snapshot} = create(:hexpm_snapshot, package_id: package.id)

      {:ok, _github_snapshot} =
        Packages.upsert_github_snapshot(%{package_id: package.id, data: %{}})

      assert {:ok, _deleted} = Packages.delete_package(package)

      assert Packages.get_package_by_name(package.name) == nil

      assert Repo.all(from(hs in Toolbox.HexpmSnapshot, where: hs.package_id == ^package.id)) ==
               []

      assert Repo.all(from(gs in Toolbox.GithubSnapshot, where: gs.package_id == ^package.id)) ==
               []
    end
  end

  describe "get_category_by_id!/1" do
    test "returns the category matching the id" do
      category = Category.find_by_name("HTTP Server")

      assert Packages.get_category_by_id!(category.id) == category
    end

    test "raises a CategoryNotFoundError naming the id when no category matches" do
      assert_raise Packages.CategoryNotFoundError, "category with id 999 not found", fn ->
        Packages.get_category_by_id!(999)
      end
    end

    test "raises a CategoryNotFoundError when the id is nil" do
      assert_raise Packages.CategoryNotFoundError, "category with id nil not found", fn ->
        Packages.get_category_by_id!(nil)
      end
    end
  end

  describe "get_category_by_permalink/1" do
    test "returns the category matching the permalink" do
      category = Category.find_by_name("HTTP Server")

      assert Packages.get_category_by_permalink(category.permalink) == category
    end

    test "returns nil when no category matches the permalink" do
      assert Packages.get_category_by_permalink("does-not-exist") == nil
    end
  end

  describe "create_hexpm_snapshot/1" do
    test "add default if missing downloads" do
      {:ok, snapshot} =
        create(:hexpm_snapshot, data: %{"downloads" => %{}})

      assert snapshot.data["downloads"] == %{"recent" => 0}
    end

    test "does not modify downloads if present" do
      {:ok, snapshot} =
        create(:hexpm_snapshot,
          data: %{"downloads" => %{"all" => 10, "recent" => 5}}
        )

      assert snapshot.data["downloads"] == %{"all" => 10, "recent" => 5}
    end
  end
end
