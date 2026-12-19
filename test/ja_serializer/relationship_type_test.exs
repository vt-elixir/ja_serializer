defmodule JaSerializer.RelationshipTypeTest do
  use ExUnit.Case

  import ExUnit.CaptureIO

  defmodule CommentSerializer do
    use JaSerializer
    def type(_comment, _conn), do: "remark"
  end

  defmodule KindSerializer do
    use JaSerializer
    def type(record, _conn), do: Map.get(record, :kind, "unknown")
  end

  defmodule TypeOnlySerializer do
    use JaSerializer
    has_one(:author, type: "Blog_User")
    has_many(:tags, type: "Blog_Tag")
  end

  defmodule SerializerAndTypeSerializer do
    use JaSerializer

    has_one(:comment,
      serializer: CommentSerializer,
      type: "ignored",
      include: true
    )

    has_many(:comments,
      serializer: CommentSerializer,
      type: "ignored",
      identifiers: :always
    )
  end

  defmodule NeitherSerializer do
    use JaSerializer
    has_one(:author, [])
    has_many(:tags)
  end

  defmodule DynamicSerializer do
    use JaSerializer
    has_one(:pet, serializer: KindSerializer)
  end

  defmodule CallbackSerializer do
    use JaSerializer

    def relationships(post, _conn) do
      %{
        author: %HasOne{type: "Blog_User", data: post.author},
        comments: %HasMany{
          serializer: CommentSerializer,
          type: "ignored",
          data: post.comments,
          identifiers: :always
        }
      }
    end
  end

  defp relationship_data(serializer, data) do
    json = JaSerializer.format(serializer, data)

    Map.new(json["data"]["relationships"] || %{}, fn {name, rel} ->
      {name, rel["data"]}
    end)
  end

  test "the type option is used verbatim without a serializer" do
    post = %{id: 1, author: %{id: 2}, tags: [3, %{id: 4}]}

    assert relationship_data(TypeOnlySerializer, post) == %{
             "author" => %{"id" => "2", "type" => "Blog_User"},
             "tags" => [
               %{"id" => "3", "type" => "Blog_Tag"},
               %{"id" => "4", "type" => "Blog_Tag"}
             ]
           }
  end

  test "the serializer's type/2 takes precedence over the type option" do
    post = %{id: 1, comment: %{id: 2}, comments: [%{id: 3}]}
    json = JaSerializer.format(SerializerAndTypeSerializer, post)

    assert relationship_data(SerializerAndTypeSerializer, post) == %{
             "comment" => %{"id" => "2", "type" => "remark"},
             "comments" => [%{"id" => "3", "type" => "remark"}]
           }

    assert [%{"id" => "2", "type" => "remark"}] = json["included"]
  end

  test "no identifiers are serialized without a serializer or type" do
    post = %{id: 1, author: %{id: 2}, tags: [%{id: 3}]}

    assert relationship_data(NeitherSerializer, post) == %{}
  end

  test "a dynamic type/2 only receives the id of an unloaded has_one" do
    loaded = %{id: 1, pet: %{id: 2, kind: "pig"}}
    unloaded = %{id: 1, pet: %Ecto.Association.NotLoaded{}, pet_id: 2}

    assert relationship_data(DynamicSerializer, loaded)["pet"]["type"] == "pig"

    assert relationship_data(DynamicSerializer, unloaded)["pet"] ==
             %{"id" => "2", "type" => "unknown"}
  end

  test "the same rules apply to relationships/2" do
    post = %{id: 1, author: %{id: 2}, comments: [%{id: 3}]}

    assert relationship_data(CallbackSerializer, post) == %{
             "author" => %{"id" => "2", "type" => "Blog_User"},
             "comments" => [%{"id" => "3", "type" => "remark"}]
           }
  end

  test "using field with a serializer and no type does not warn" do
    warning =
      capture_io(:stderr, fn ->
        defmodule FieldWithSerializer do
          use JaSerializer
          has_one(:author, serializer: CommentSerializer, field: :writer)
          has_many(:comments, serializer: CommentSerializer, field: :remarks)
        end
      end)

    assert warning == ""
  end

  test "using field without a serializer or type warns" do
    warning =
      capture_io(:stderr, fn ->
        defmodule FieldAlone do
          use JaSerializer
          has_one(:author, field: :writer)
        end
      end)

    assert warning =~ "must be used with a `type` or `serializer` option"
  end
end
