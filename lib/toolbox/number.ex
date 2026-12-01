defmodule Toolbox.Number do
  @units [
    {1_000_000_000_000_000, "q"},
    {1_000_000_000_000, "t"},
    {1_000_000_000, "b"},
    {1_000_000, "m"},
    {1_000, "k"}
  ]

  def to_human(number) when is_integer(number) do
    case Enum.find(@units, fn {divisor, _label} -> number >= divisor end) do
      {divisor, label} ->
        number
        |> Decimal.div(divisor)
        |> Decimal.round(1, :half_up)
        |> Decimal.to_string(:normal)
        |> delimit()
        |> Kernel.<>(label)

      nil ->
        number
        |> Integer.to_string()
        |> delimit()
    end
  end

  # Inserts a comma every three digits of the integer part
  defp delimit(string) do
    Regex.replace(~r/\B(?=(\d{3})+(?!\d))/, string, ",")
  end
end
