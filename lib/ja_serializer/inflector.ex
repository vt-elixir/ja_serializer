defmodule JaSerializer.Inflector do
  @moduledoc false

  # Adapted from Inflex (https://github.com/nurugger07/inflex), Apache-2.0.

  @uncountable ~w(aircraft bellows bison deer equipment fish hovercraft information jeans means measles money moose news pants police rice series sheep spacecraft species swine tights tongs trousers)

  def camelize(word) do
    case Regex.split(~r/[-_]|(?=[A-Z])/, word, trim: true) do
      [] ->
        ""

      [h | t] ->
        Enum.join([String.downcase(h) | Enum.map(t, &String.capitalize/1)])
    end
  end

  def underscore(word) do
    word
    |> String.replace(~r/([A-Z]+)([A-Z][a-z])/, "\\1_\\2")
    |> String.replace(~r/([a-z\d])([A-Z])/, "\\1_\\2")
    |> String.replace("-", "_")
    |> String.downcase()
  end

  def pluralize(word) when word in @uncountable, do: word

  def pluralize(word) do
    {regex, replacement} =
      Enum.find(plural_rules(), fn {regex, _} -> Regex.match?(regex, word) end)

    Regex.replace(regex, word, replacement)
  end

  defp plural_rules do
    [
      {~r/(alumn|cact|fung|radi|stimul|syllab)us/i, "\\1i"},
      {~r/(alg|antenn|amoeb|larv|vertebr)a/i, "\\1ae"},
      {~r/^(gen)us$/i, "\\1era"},
      {~r/(pe)rson$/i, "\\1ople"},
      {~r/^(zombie)s$/i, "\\1"},
      {~r/(g)oose$/i, "\\1eese"},
      {~r/(criteri)on/i, "\\1a"},
      {~r/^(men)$/i, "\\1"},
      {~r/^(women)/i, "\\1"},
      {~r/^(echo)$/i, "\\1es"},
      {~r/^(hero)$/i, "\\1es"},
      {~r/^(potato)/i, "\\1es"},
      {~r/^(tomato)/i, "\\1es"},
      {~r/^(t)ooth$/i, "\\1eeth"},
      {~r/^(l)ouse$/i, "\\1ice"},
      {~r/^(addend|bacteri|curricul|dat|memorand|quant)um$/i, "\\1a"},
      {~r/^(di)e$/i, "\\1ce"},
      {~r/^(f)oot$/i, "\\1eet"},
      {~r/^(phenomen)on/i, "\\1a"},
      {~r/(child)$/i, "\\1ren"},
      {~r/(m)an$/i, "\\1en"},
      {~r/(m|l)ouse/i, "\\1ice"},
      {~r/(database)s$/i, "\\1"},
      {~r/(quiz)$/i, "\\1zes"},
      {~r/^(ox)$/i, "\\1en"},
      {~r/(matr|vert|ind)ix|ex$/i, "\\1ices"},
      {~r/(x|ch|ss|sh)$/i, "\\1es"},
      {~r/([^aeiouy]|qu)y$/i, "\\1ies"},
      {~r/(hive)$/i, "\\1s"},
      {~r/(sc[au]rf)$/i, "\\1s"},
      {~r/(?:([^f])fe|((hoo)|([lra]))f)$/i, "\\2\\1ves"},
      {~r/sis$/i, "ses"},
      {~r/([ti])um$/i, "\\1a"},
      {~r/(buffal|tomat)o$/i, "\\1oes"},
      {~r/(octop|vir)us$/i, "\\1i"},
      {~r/(bus|alias|status|canvas)$/i, "\\1es"},
      {~r/(ax|test)is$/i, "\\1es"},
      {~r/s$/i, "s"},
      {~r/data$/i, "data"},
      {~r/$/i, "s"}
    ]
  end
end
