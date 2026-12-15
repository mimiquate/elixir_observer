defmodule ToolboxWeb.Components.PackageVersionTest do
  use ToolboxWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import ToolboxWeb.Components.PackageVersion

  alias Toolbox.Package.HexpmRequirement
  alias Toolbox.Package.HexpmVersion

  describe "package_version/1" do
    setup do
      package = %{
        name: "bandit",
        versions: [
          %{version: "1.7.0", is_retired?: false},
          %{version: "1.6.0", is_retired?: false}
        ],
        latest_stable_version: "1.7.0",
        docs_html_url: "https://hexdocs.pm/bandit/",
        changelog_url: nil
      }

      version = %HexpmVersion{
        version: "1.7.0",
        published_at: ~U[2025-03-26 00:00:00Z],
        required: [],
        optional: []
      }

      {:ok, package: package, version: version}
    end

    test "renders the go to latest version link when a non-latest version is selected", %{
      package: package,
      version: version
    } do
      version = %{version | version: "1.6.0"}

      html =
        render_component(&package_version/1,
          package: package,
          current_version: "1.6.0",
          version: version,
          requirements_description: %{}
        )

      doc = LazyHTML.from_document(html)

      link = LazyHTML.query(doc, data_test_attr(:go_to_latest_version))

      assert 1 == node_count(link)
      assert LazyHTML.attribute(link, "href") == ["/packages/bandit"]
    end

    test "does not render the go to latest version link when the latest version is selected", %{
      package: package,
      version: version
    } do
      html =
        render_component(&package_version/1,
          package: package,
          current_version: "1.7.0",
          version: version,
          requirements_description: %{}
        )

      doc = LazyHTML.from_document(html)

      assert 0 ==
               doc
               |> LazyHTML.query(data_test_attr(:go_to_latest_version))
               |> node_count()
    end

    test "does not render the go to latest version link when there is no latest stable version",
         %{package: package} do
      package = %{
        package
        | versions: [
            %{version: "1.7.0-rc.0", is_retired?: false},
            %{version: "1.6.0-rc.0", is_retired?: false}
          ],
          latest_stable_version: nil
      }

      html =
        render_component(&package_version/1,
          package: package,
          current_version: "1.6.0-rc.0",
          version: nil,
          requirements_description: %{}
        )

      doc = LazyHTML.from_document(html)

      assert 0 ==
               doc
               |> LazyHTML.query(data_test_attr(:go_to_latest_version))
               |> node_count()
    end

    test "renders the dependencies count", %{package: package, version: version} do
      version = %{
        version
        | required: [
            %HexpmRequirement{name: "plug", requirement: "~> 1.14"},
            %HexpmRequirement{name: "telemetry", requirement: "~> 1.0"}
          ]
      }

      html =
        render_component(&package_version/1,
          package: package,
          current_version: "1.7.0",
          version: version,
          requirements_description: %{}
        )

      doc = LazyHTML.from_document(html)

      count = LazyHTML.query(doc, data_test_attr(:dependencies_count))

      assert LazyHTML.text(count) |> String.trim() == "2 packages"
    end

    test "does not render the dependencies count when there are no dependencies", %{
      package: package,
      version: version
    } do
      html =
        render_component(&package_version/1,
          package: package,
          current_version: "1.7.0",
          version: version,
          requirements_description: %{}
        )

      doc = LazyHTML.from_document(html)

      assert 0 ==
               doc
               |> LazyHTML.query(data_test_attr(:dependencies_count))
               |> node_count()
    end

    test "renders the empty message when there are no dependencies", %{
      package: package,
      version: version
    } do
      html =
        render_component(&package_version/1,
          package: package,
          current_version: "1.7.0",
          version: version,
          requirements_description: %{}
        )

      doc = LazyHTML.from_document(html)

      empty = LazyHTML.query(doc, data_test_attr(:dependencies_empty))

      assert LazyHTML.text(empty) |> String.trim() == "This package has no dependencies"
    end

    test "renders the dependency list when there are dependencies", %{
      package: package,
      version: version
    } do
      version = %{
        version
        | required: [
            %HexpmRequirement{name: "plug", requirement: "~> 1.14"},
            %HexpmRequirement{name: "telemetry", requirement: "~> 1.0"}
          ]
      }

      html =
        render_component(&package_version/1,
          package: package,
          current_version: "1.7.0",
          version: version,
          requirements_description: %{"plug" => "Compose web applications with functions"}
        )

      doc = LazyHTML.from_document(html)

      plug = LazyHTML.query(doc, data_test_attr(:dependency, "plug"))

      assert LazyHTML.text(plug) =~ "~> 1.14"
      assert LazyHTML.text(plug) =~ "Compose web applications with functions"

      assert plug |> LazyHTML.query("a") |> LazyHTML.attribute("href") == ["/packages/plug"]

      assert 1 ==
               doc
               |> LazyHTML.query(data_test_attr(:dependency, "telemetry"))
               |> node_count()

      assert 0 ==
               doc
               |> LazyHTML.query(data_test_attr(:dependencies_empty))
               |> node_count()
    end

    # Checks what's rendered, not what's visible (the toggle runs on the client)
    test "renders the optional dependency list when there are optional dependencies", %{
      package: package,
      version: version
    } do
      version = %{
        version
        | optional: [%HexpmRequirement{name: "jason", requirement: "~> 1.0"}]
      }

      html =
        render_component(&package_version/1,
          package: package,
          current_version: "1.7.0",
          version: version,
          requirements_description: %{}
        )

      doc = LazyHTML.from_document(html)

      assert 1 ==
               doc
               |> LazyHTML.query(data_test_attr(:dependency, "jason"))
               |> node_count()
    end
  end
end
