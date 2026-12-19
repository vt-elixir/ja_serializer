defmodule JaSerializer.Builder.LinkTest do
  use ExUnit.Case

  defmodule ArticleSerializer do
    use JaSerializer

    has_many(
      :comments,
      serializer: JaSerializer.Builder.LinkTest.CommentSerializer,
      link: "comments?article_id=:id"
    )
  end

  defmodule PostSerializer do
    use JaSerializer

    has_many(
      :comments,
      serializer: JaSerializer.Builder.LinkTest.CommentSerializer,
      link: "articles/:id/comments#all"
    )
  end

  defmodule CommentSerializer do
    use JaSerializer
  end

  defmodule PathSerializer do
    use JaSerializer

    location("/posts/:id")
  end

  defmodule FixedAddressSerializer do
    use JaSerializer

    location("https://api.example.com/posts/:id")
  end

  defmodule FullUrlSerializer do
    use JaSerializer

    location(:article_url)

    def article_url(article, conn) do
      "#{conn.scheme}://#{conn.host}:#{conn.port}/articles/#{article.id}"
    end
  end

  test "id in url path" do
    c1 = %TestModel.Comment{id: "c1", body: "c1"}
    c2 = %TestModel.Comment{id: "c2", body: "c2"}
    a1 = %TestModel.Article{id: "a1", title: "a1", comments: [c1, c2]}

    context = %{data: a1, conn: %{}, serializer: ArticleSerializer, opts: []}
    primary_resource = JaSerializer.Builder.ResourceObject.build(context)

    %JaSerializer.Builder.ResourceObject{
      relationships: [
        %JaSerializer.Builder.Relationship{
          :links => [%JaSerializer.Builder.Link{href: href}]
        }
      ]
    } = primary_resource

    assert href == "comments?article_id=a1"
  end

  test "id in query params" do
    c1 = %TestModel.Comment{id: "c1", body: "c1"}
    c2 = %TestModel.Comment{id: "c2", body: "c2"}
    a1 = %TestModel.Article{id: "a1", title: "a1", comments: [c1, c2]}

    context = %{data: a1, conn: %{}, serializer: PostSerializer, opts: []}
    primary_resource = JaSerializer.Builder.ResourceObject.build(context)

    %JaSerializer.Builder.ResourceObject{
      relationships: [
        %JaSerializer.Builder.Relationship{
          :links => [%JaSerializer.Builder.Link{href: href}]
        }
      ]
    } = primary_resource

    assert href == "articles/a1/comments#all"
  end

  test "location string does not get a scheme or host from the conn" do
    conn = %Plug.Conn{scheme: :https, host: "example.com", port: 4001}
    json = JaSerializer.format(PathSerializer, %{id: 1}, conn)

    assert json["data"]["links"]["self"] == "/posts/1"
  end

  test "location string can include a full address" do
    json = JaSerializer.format(FixedAddressSerializer, %{id: 1})

    assert json["data"]["links"]["self"] == "https://api.example.com/posts/1"
  end

  test "location function can build a full url from the conn" do
    conn = %Plug.Conn{scheme: :https, host: "example.com", port: 4001}
    json = JaSerializer.format(FullUrlSerializer, [%{id: 1}, %{id: 2}], conn)

    assert Enum.map(json["data"], & &1["links"]["self"]) == [
             "https://example.com:4001/articles/1",
             "https://example.com:4001/articles/2"
           ]
  end
end
