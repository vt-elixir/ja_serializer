defmodule JaSerializer.CamelCasedBench do
  use Benchfella

  defmodule ArticleSerializer do
    use JaSerializer

    attributes([
      :title,
      :body_html,
      :word_count,
      :published_at,
      :is_featured_article
    ])
  end

  @article %{
    id: 1,
    title: "title",
    body_html: "body",
    word_count: 100,
    published_at: "2026-01-01",
    is_featured_article: true
  }

  @params %{
    "data" => %{
      "type" => "article",
      "attributes" => %{
        "title" => "title",
        "bodyHtml" => "body",
        "wordCount" => 100,
        "publishedAt" => "2026-01-01",
        "isFeaturedArticle" => true
      }
    }
  }

  setup_all do
    Application.put_env(:ja_serializer, :key_format, :camel_cased)
    {:ok, nil}
  end

  teardown_all _ do
    Application.delete_env(:ja_serializer, :key_format)
  end

  bench "format one item" do
    JaSerializer.format(ArticleSerializer, @article)
  end

  bench "format 25 items", data: List.duplicate(@article, 25) do
    JaSerializer.format(ArticleSerializer, data)
  end

  bench "parse params" do
    JaSerializer.ParamParser.parse(@params)
  end
end
