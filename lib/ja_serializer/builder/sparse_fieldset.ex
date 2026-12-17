defmodule JaSerializer.Builder.SparseFieldset do
  @moduledoc false

  alias JaSerializer.Builder.Utils
  alias JaSerializer.Formatter
  alias JaSerializer.ParamParser

  def filter(attributes_or_relationships, %{opts: opts} = context) do
    case requested_fieldset(opts[:fields], context) do
      nil -> attributes_or_relationships
      fieldset -> keep_requested(attributes_or_relationships, fieldset)
    end
  end

  def filter(attributes_or_relationships, _context_without_opts),
    do: attributes_or_relationships

  defp requested_fieldset(fieldsets_by_type, context)
       when is_map(fieldsets_by_type) do
    %{serializer: serializer, data: data, conn: conn} = context
    type = Utils.fetch_type!(serializer, data, conn)

    with nil <- fieldsets_by_type[type],
         nil <- fieldsets_by_type[to_string(type)] do
      fieldsets_by_type[type_as_deserialized_param_key(type)]
    end
  end

  defp requested_fieldset(_no_fieldsets, _context), do: nil

  defp type_as_deserialized_param_key(type),
    do: type |> to_string() |> ParamParser.Utils.format_key()

  defp keep_requested(attributes_or_relationships, fieldset) do
    requested_names = requested_document_names(fieldset)

    Enum.filter(attributes_or_relationships, fn {serializer_key, _value} ->
      document_name(serializer_key) in requested_names
    end)
  end

  defp requested_document_names(comma_separated)
       when is_binary(comma_separated),
       do: String.split(comma_separated, ",")

  defp requested_document_names(names_or_serializer_keys)
       when is_list(names_or_serializer_keys) do
    Enum.map(names_or_serializer_keys, fn
      serializer_key when is_atom(serializer_key) ->
        document_name(serializer_key)

      name_from_client ->
        name_from_client
    end)
  end

  defp requested_document_names(_malformed_param), do: []

  defp document_name(serializer_key),
    do: Formatter.Utils.format_key(serializer_key)
end
