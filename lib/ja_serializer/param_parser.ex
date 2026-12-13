defprotocol JaSerializer.ParamParser do
  @dialyzer {:nowarn_function, __protocol__: 1}
  @fallback_to_any true
  def parse(params)
end

defimpl JaSerializer.ParamParser, for: Any do
  def parse(data), do: data
end

defimpl JaSerializer.ParamParser, for: List do
  def parse(list), do: Enum.map(list, &JaSerializer.ParamParser.parse/1)
end

defimpl JaSerializer.ParamParser, for: Map do
  def parse(map) do
    Enum.reduce(map, %{}, fn {key, val}, map ->
      key = JaSerializer.ParamParser.Utils.format_key(key)
      Map.put(map, key, JaSerializer.ParamParser.parse(val))
    end)
  end
end

defmodule JaSerializer.ParamParser.Utils do
  @moduledoc false

  def format_key(key) do
    case Application.get_env(:ja_serializer, :key_format, :dasherized) do
      :dasherized -> dash_to_underscore(key)
      :camel_cased -> uppercase_to_underscore(key)
      :underscored -> key
      {:custom, module, _, fun} -> apply(module, fun, [key])
      _ -> key
    end
  end

  defp dash_to_underscore(key), do: String.replace(key, "-", "_")
  defp uppercase_to_underscore(key), do: JaSerializer.Inflector.underscore(key)
end
