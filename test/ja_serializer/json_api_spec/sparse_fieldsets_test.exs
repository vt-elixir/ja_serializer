defmodule JaSerializer.JsonApiSpec.SparseFieldsetsTest do
  use ExUnit.Case, async: false

  defmodule AuthorSerializer do
    use JaSerializer
    def type, do: "people"
    attributes [:first_name, :last_name]
  end

  defmodule ArticleSerializer do
    use JaSerializer
    def type, do: "articles"
    location "/articles/:id"
    attributes [:title, :body_text, :word_count]

    has_one :lead_author, serializer: AuthorSerializer, include: true
    has_many :related_posts, link: "/articles/:id/related-posts"

    def word_count(_article, _conn), do: 2
    def meta(_article, _conn), do: %{version: 1}
  end

  defmodule StringKeySerializer do
    use JaSerializer, dsl: false
    def type, do: "articles"

    def attributes(_article, _conn),
      do: %{"title" => "Title", "body_text" => "Body"}
  end

  defmodule KeywordSerializer do
    use JaSerializer, dsl: false
    def type, do: "articles"
    def attributes(_article, _conn), do: [title: "Title", body_text: "Body"]

    def relationships(_article, _conn) do
      [
        lead_author: %HasOne{links: [related: "/author"]},
        related_posts: %HasMany{links: [related: "/posts"]}
      ]
    end
  end

  defmodule AdminUserSerializer do
    use JaSerializer
    attributes [:first_name, :last_name]
    has_one :home_town, link: "/town"
  end

  defmodule AtomTypeSerializer do
    use JaSerializer
    def type, do: :"admin-user"
    attributes [:first_name, :last_name]
  end

  defmodule DynamicTypeSerializer do
    use JaSerializer
    def type(data, _conn), do: data.type
    attributes [:first_name, :last_name]
  end

  defmodule TeamSerializer do
    use JaSerializer
    has_many :members, serializer: DynamicTypeSerializer, include: true
  end

  defmodule PrefixedUppercaseKeys do
    def serialize(key), do: "x" <> String.upcase(key)
    def deserialize("x" <> key), do: String.downcase(key)
    def deserialize(key), do: key
  end

  @article %{
    id: 1,
    title: "Title",
    body_text: "Two words",
    lead_author: %{id: 9, first_name: "Ann", last_name: "Lee"}
  }

  @every_article_field [
    "body-text",
    "lead-author",
    "related-posts",
    "title",
    "word-count"
  ]

  @user %{id: 1, first_name: "Ann", last_name: "Lee"}
  @every_user_field ["first-name", "home-town", "last-name"]

  setup :reset_global_key_format_on_exit

  defp reset_global_key_format_on_exit(_context) do
    on_exit(fn -> Application.delete_env(:ja_serializer, :key_format) end)
  end

  defp serialize(fields, serializer \\ ArticleSerializer, data \\ @article) do
    JaSerializer.format(serializer, data, %{}, fields: fields)
  end

  defp field_names(resource) do
    attributes = Map.keys(resource["attributes"] || %{})
    relationships = Map.keys(resource["relationships"] || %{})
    Enum.sort(attributes ++ relationships)
  end

  defp deserialized_fields_param(query) do
    conn =
      :get
      |> Plug.Test.conn("/?" <> query)
      |> Plug.Parsers.call(Plug.Parsers.init(parsers: []))
      |> JaSerializer.Deserializer.call([])

    conn.params["fields"]
  end

  defp returned_fields(requested, serializer \\ ArticleSerializer) do
    field_names(serialize(%{"articles" => requested}, serializer)["data"])
  end

  describe "a client requesting a restricted set of fields" do
    test "gets multi-word attributes" do
      assert returned_fields("body-text") == ["body-text"]
    end

    test "gets attributes defined by a function" do
      assert returned_fields("word-count") == ["word-count"]
    end

    test "gets multi-word relationships" do
      assert returned_fields("related-posts") == ["related-posts"]
    end

    test "gets attributes and relationships from the same list" do
      assert returned_fields("title,lead-author") == ["lead-author", "title"]
    end

    test "gets no additional fields for any resource of the type" do
      articles = [@article, %{@article | id: 2}]

      json = serialize(%{"articles" => "title"}, ArticleSerializer, articles)

      assert Enum.map(json["data"], &field_names/1) == [["title"], ["title"]]
    end

    test "gets no additional fields for included resources of the type" do
      assert [author] = serialize(%{"people" => "first-name"})["included"]

      assert field_names(author) == ["first-name"]
    end

    test "still gets id, type, links and meta" do
      resource = serialize(%{"articles" => ""})["data"]

      assert %{"id" => "1", "type" => "articles"} = resource
      assert resource["links"] == %{"self" => "/articles/1"}
      assert resource["meta"] == %{version: 1}
    end

    test "still gets included resources when their linkage is excluded" do
      json = serialize(%{"articles" => "title"})

      refute Map.has_key?(json["data"], "relationships")
      assert [%{"id" => "9", "type" => "people"}] = json["included"]
    end
  end

  describe "an empty value" do
    test "returns no fields" do
      assert returned_fields("") == []
    end

    test "returns no fields for included resources" do
      assert [author] = serialize(%{"people" => ""})["included"]
      assert field_names(author) == []
    end
  end

  describe "a type without a set of fields" do
    test "returns all of its fields" do
      assert [author] = serialize(%{"articles" => "title"})["included"]
      assert field_names(author) == ["first-name", "last-name"]
    end

    test "returns all of its fields when the set is nil" do
      assert returned_fields(nil) == @every_article_field
    end
  end

  describe "field names" do
    test "are ignored when unknown" do
      assert returned_fields("title,nope") == ["title"]
      assert returned_fields("nope") == []
    end

    test "do not create atoms" do
      name = "unknown-field-#{System.unique_integer([:positive])}"

      assert returned_fields(name) == []
      assert_raise ArgumentError, fn -> String.to_existing_atom(name) end
    end

    test "are case sensitive" do
      assert returned_fields("Title") == []
    end

    test "have to match the names in the document" do
      assert returned_fields("body_text") == []
    end

    test "can be empty within the list" do
      assert returned_fields(",title,") == ["title"]
    end

    test "can be given as a list of strings" do
      assert returned_fields(["body-text"]) == ["body-text"]
    end

    test "can be given as a list of atoms" do
      assert returned_fields([:body_text, :lead_author]) ==
               ["body-text", "lead-author"]
    end

    test "return no fields when malformed, like nested params" do
      nested_param = %{"title" => "1"}

      for malformed <- [nested_param, [nested_param], 1, true, false] do
        assert returned_fields(malformed) == []
      end
    end

    test "match attributes with string keys" do
      assert returned_fields("body-text", StringKeySerializer) == ["body-text"]
    end

    test "match attributes and relationships in keyword lists" do
      assert returned_fields("body-text,lead-author", KeywordSerializer) ==
               ["body-text", "lead-author"]
    end

    for {key_format, attribute, relationship} <- [
          {:dasherized, "body-text", "lead-author"},
          {:underscored, "body_text", "lead_author"},
          {:camel_cased, "bodyText", "leadAuthor"},
          {{:custom, PrefixedUppercaseKeys, :serialize}, "xBODY_TEXT",
           "xLEAD_AUTHOR"},
          {{:custom, PrefixedUppercaseKeys, :serialize, :deserialize},
           "xBODY_TEXT", "xLEAD_AUTHOR"}
        ] do
      @key_format key_format
      @names [attribute, relationship]

      test "follow the #{inspect(key_format)} key format" do
        Application.put_env(:ja_serializer, :key_format, @key_format)

        assert returned_fields(Enum.join(@names, ",")) == Enum.sort(@names)
      end
    end
  end

  describe "type names" do
    test "match params from the Deserializer" do
      fields = deserialized_fields_param("fields[admin-user]=first-name")

      assert fields == %{"admin_user" => "first-name"}
      json = serialize(fields, AdminUserSerializer, @user)
      assert field_names(json["data"]) == ["first-name"]
    end

    test "match params from the Deserializer with an empty value" do
      fields = deserialized_fields_param("fields[admin-user]=")

      json = serialize(fields, AdminUserSerializer, @user)
      assert field_names(json["data"]) == []
    end

    for {key_format, type} <- [
          {:dasherized, "admin-user"},
          {:underscored, "admin_user"},
          {:camel_cased, "adminUser"},
          {{:custom, PrefixedUppercaseKeys, :serialize, :deserialize},
           "xADMIN_USER"}
        ] do
      @key_format key_format
      @type_name type

      test "match with the #{inspect(key_format)} key format" do
        Application.put_env(:ja_serializer, :key_format, @key_format)
        data = Map.put(@user, :type, @type_name)
        raw_param = %{@type_name => ""}
        deserialized_param = deserialized_fields_param("fields[#{@type_name}]=")

        for fields <- [raw_param, deserialized_param] do
          json = serialize(fields, DynamicTypeSerializer, data)
          assert field_names(json["data"]) == []
        end
      end
    end

    test "match dynamic types of included resources from the Deserializer" do
      members = [
        Map.put(@user, :type, "admin-user"),
        Map.merge(@user, %{id: 2, type: "guest-user"})
      ]

      fields = deserialized_fields_param("fields[admin-user]=last-name")

      json = serialize(fields, TeamSerializer, %{id: 1, members: members})

      included = Map.new(json["included"], &{&1["type"], field_names(&1)})

      assert included == %{
               "admin-user" => ["last-name"],
               "guest-user" => ["first-name", "last-name"]
             }
    end

    test "prefer an exact match" do
      fields = %{"admin-user" => "first-name", "admin_user" => "last-name"}

      json = serialize(fields, AdminUserSerializer, @user)
      assert field_names(json["data"]) == ["first-name"]
    end

    test "prefer an exact match when its value is empty" do
      fields = %{"admin-user" => "", "admin_user" => "last-name"}

      json = serialize(fields, AdminUserSerializer, @user)
      assert field_names(json["data"]) == []
    end

    test "return no fields when the value is false" do
      json = serialize(%{"admin-user" => false}, AdminUserSerializer, @user)
      assert field_names(json["data"]) == []
    end

    test "are case sensitive" do
      json = serialize(%{"Admin-User" => ""}, AdminUserSerializer, @user)

      assert field_names(json["data"]) == @every_user_field
    end

    test "match types that are atoms" do
      raw_param = %{"admin-user" => ""}
      deserialized_param = %{"admin_user" => ""}
      atom_key = %{"admin-user": ""}

      for fields <- [raw_param, deserialized_param, atom_key] do
        json = serialize(fields, AtomTypeSerializer, @user)
        assert field_names(json["data"]) == []
      end
    end
  end
end
