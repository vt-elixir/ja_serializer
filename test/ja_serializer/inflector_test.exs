defmodule JaSerializer.InflectorTest do
  use ExUnit.Case, async: true

  alias JaSerializer.Inflector

  test "camelize" do
    for {input, expected} <- [
          {"approved_comments", "approvedComments"},
          {"approved-comments", "approvedComments"},
          {"ApprovedComments", "approvedComments"},
          {"approvedComments", "approvedComments"},
          {"address_line_1", "addressLine1"},
          {"foo__bar", "fooBar"},
          {"_private", "private"},
          {"HTMLParser", "hTMLParser"},
          {"", ""}
        ] do
      assert Inflector.camelize(input) == expected
    end
  end

  test "underscore" do
    for {input, expected} <- [
          {"approvedComments", "approved_comments"},
          {"ApprovedComments", "approved_comments"},
          {"page-size", "page_size"},
          {"line2Text", "line2_text"},
          {"HTMLParser", "html_parser"},
          {"parseHTML", "parse_html"},
          {"foo.bar", "foo.bar"},
          {"", ""}
        ] do
      assert Inflector.underscore(input) == expected
    end
  end

  test "pluralize" do
    for {input, expected} <- [
          {"article", "articles"},
          {"articles", "articles"},
          {"new-article", "new-articles"},
          {"blog_post", "blog_posts"},
          {"category", "categories"},
          {"day", "days"},
          {"box", "boxes"},
          {"status", "statuses"},
          {"person", "people"},
          {"Person", "People"},
          {"child", "children"},
          {"index", "indices"},
          {"shelf", "shelves"},
          {"wife", "wives"},
          {"analysis", "analyses"},
          {"datum", "data"},
          {"data", "data"},
          {"news", "news"},
          {"series", "series"},
          {"complex", "complices"},
          {"media", "medias"}
        ] do
      assert Inflector.pluralize(input) == expected
    end
  end
end
