defmodule JaSerializer.Builder.Attribute do
  @moduledoc false

  alias JaSerializer.Builder.SparseFieldset

  defstruct [:key, :value]

  def build(context) do
    context
    |> attributes
    |> SparseFieldset.filter(context)
    |> Enum.map(&do_build/1)
  end

  defp attributes(%{serializer: serializer, data: data, conn: conn}) do
    serializer.attributes(data, conn)
  end

  defp do_build({key, value}), do: %__MODULE__{key: key, value: value}
end
