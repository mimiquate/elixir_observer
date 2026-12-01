defmodule Toolbox.NumberTest do
  use ExUnit.Case, async: true

  alias Toolbox.Number

  describe "to_human/1" do
    test "leaves numbers below a thousand as they are" do
      assert Number.to_human(0) == "0"
      assert Number.to_human(7) == "7"
      assert Number.to_human(999) == "999"
    end

    test "abbreviates with one decimal and the matching suffix" do
      assert Number.to_human(1_000) == "1.0k"
      assert Number.to_human(12_345) == "12.3k"
      assert Number.to_human(1_000_000) == "1.0m"
      assert Number.to_human(1_000_000_000) == "1.0b"
      assert Number.to_human(2_500_000_000_000) == "2.5t"
      assert Number.to_human(1_000_000_000_000_000) == "1.0q"
    end

    test "rounds half up" do
      assert Number.to_human(1_049) == "1.0k"
      assert Number.to_human(1_050) == "1.1k"
      assert Number.to_human(1_250) == "1.3k"
      assert Number.to_human(1_250_000) == "1.3m"
    end

    test "keeps the suffix when rounding reaches the next unit" do
      assert Number.to_human(999_949) == "999.9k"
      assert Number.to_human(999_950) == "1,000.0k"
      assert Number.to_human(999_999_999) == "1,000.0m"
    end

    test "delimits thousands beyond the largest suffix" do
      assert Number.to_human(1_234_567_890_000_000_000) == "1,234.6q"
    end

    test "delimits negative numbers without abbreviating them" do
      assert Number.to_human(-5) == "-5"
      assert Number.to_human(-1_500) == "-1,500"
    end
  end
end
