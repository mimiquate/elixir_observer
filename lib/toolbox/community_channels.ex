defmodule Toolbox.CommunityChannels do
  alias Toolbox.Package
  alias Toolbox.Package.CommunityChannel
  alias Ecto.Changeset

  defmodule Parser do
    def parse(blob, file) do
      json = Jason.decode!(blob)

      channels =
        json["channels"]
        |> Enum.map(fn channel_attrs ->
          %CommunityChannel{}
          |> CommunityChannel.changeset(channel_attrs)
          |> Changeset.apply_action(:validate)
          |> case do
            {:ok, data} ->
              data

            {:error, changeset} ->
              raise "Error loading Community Channels from JSON file. Errors: #{inspect(changeset.errors)}"
          end
        end)

      {Path.basename(file, ".json"), channels}
    end
  end

  Module.register_attribute(__MODULE__, :raw_channels, accumulate: true)

  for file <-
        Path.join(["community_channels", "*.json"])
        |> Path.relative_to_cwd()
        |> Path.expand()
        |> Path.wildcard() do
    @external_resource file
    @raw_channels file |> File.read!() |> Parser.parse(file)
  end

  @channels Enum.into(@raw_channels, %{})

  Module.delete_attribute(__MODULE__, :raw_channels)

  @spec find_by_package(Package.t()) :: [CommunityChannel.t()]
  def find_by_package(%Package{name: name}) do
    Map.get(@channels, name, [])
  end
end
