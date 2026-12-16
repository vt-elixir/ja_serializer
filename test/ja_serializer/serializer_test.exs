defmodule JaSerializer.SerializerTest do
  use ExUnit.Case

  defmodule ArticleSerializer do
    use JaSerializer
    attributes([:title])
    attributes([:body])
    has_many(:comments)
  end

  defmodule ArticleView do
    use JaSerializer
    attributes([:title, :body])
    has_many(:comments)

    def attributes(article, conn) do
      super(article, conn) |> Map.take([:title])
    end

    def comments(_a, _c), do: [:bar]
  end

  defmodule CustomArticle do
    use JaSerializer

    def type, do: "article"

    def attributes(article, _conn) do
      Map.take(article, [:body])
    end
  end

  defmodule InlineByCompilerArticle do
    use JaSerializer

    # Inline by compiler methods
    attributes([:length, :pop_in, :raise])

    def length(_article, _conn), do: 1
  end

  defmodule FormatAttributeSerializer do
    use JaSerializer
    attributes([:format])
  end

  defmodule FormatRelationshipSerializer do
    use JaSerializer
    has_one(:format, type: "formats")
  end

  @serializer ArticleSerializer
  @view ArticleView
  @custom CustomArticle
  @inline_by_compiler InlineByCompilerArticle

  test "it should determine the type" do
    assert @serializer.type == "article"
    assert @view.type == "article"
    assert @custom.type == "article"
  end

  test "it should return the attributes" do
    article = %TestModel.Article{title: "test", body: "test"}

    assert @serializer.attributes(article, %{}) == %{
             title: "test",
             body: "test"
           }

    assert @view.attributes(article, %{}) == %{title: "test"}
    assert @custom.attributes(article, %{}) == %{body: "test"}

    assert @inline_by_compiler.attributes(article, %{}) == %{
             length: 1,
             pop_in: nil,
             raise: nil
           }
  end

  test "has_many should define an overridable relationship data function" do
    article = %TestModel.Article{title: "test", body: "test", comments: [:foo]}
    assert @serializer.comments(article, %{}) == [:foo]
    assert @view.comments(article, %{}) == [:bar]
  end

  # The refute has to come first, as format/4 loops forever if format/3 exists
  test "format can be used as an attribute name" do
    refute function_exported?(FormatAttributeSerializer, :format, 3)

    json =
      JaSerializer.format(FormatAttributeSerializer, %{id: 1, format: "pdf"})

    assert json["data"]["attributes"] == %{"format" => "pdf"}
  end

  test "format can be used as a relationship name" do
    refute function_exported?(FormatRelationshipSerializer, :format, 3)

    json =
      JaSerializer.format(FormatRelationshipSerializer, %{id: 1, format: 2})

    assert json["data"]["relationships"]["format"] == %{
             "data" => %{"id" => "2", "type" => "formats"}
           }
  end

  test "it should pluralize the type when declared in config" do
    Application.put_env(:ja_serializer, :pluralize_types, true)

    defmodule NewArticleSerializer do
      use JaSerializer
      attributes([:title, :body])
      has_many(:comments)
    end

    assert NewArticleSerializer.type() == "new-articles"

    Application.delete_env(:ja_serlializer, :pluralized_types)
  end

  test "it should raise an exception when using a reserved keyword" do
    [
      :id,
      :type,
      :attributes,
      :relationships,
      :links,
      :meta,
      :preload
    ]
    |> Enum.each(fn k ->
      assert_raise JaSerializer.ReservedKeywordError,
                   ~r/^The attribute `#{k}` is a reserved keyword/,
                   fn ->
                     defmodule ReservedKeywordSerializer do
                       use JaSerializer
                       attributes([k])
                     end
                   end
    end)
  end
end
