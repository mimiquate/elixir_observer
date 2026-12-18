defmodule Toolbox.Package.CommunityChannel do
  defstruct [
    :platform,
    :url
  ]

  import Ecto.Changeset

  @type t :: %__MODULE__{
          platform: String.t(),
          url: String.t()
        }

  @schema_types %{
    platform: :string,
    url: :string
  }

  def changeset(struct, attrs) do
    {struct, @schema_types}
    |> cast(attrs, Map.keys(@schema_types))
    |> validate_required([:platform, :url])
    |> validate_inclusion(:platform, ["slack", "discord"])
  end
end
