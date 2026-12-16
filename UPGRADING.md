# Upgrade Guide

## Upgrading from 0.x to 1.0

JaSerializer 1.0 requires Elixir 1.15 or later.

### Use `data` to pass resources to views

```elixir
# Before
render(conn, "show.json-api", model: article)
render(conn, "show.json-api", article: article)

# After
render(conn, "show.json-api", data: article)
```

`data` is now required, so use `data: nil` if there is no resource.

### Use `json-api` templates instead of `json`

```elixir
# Before
render(conn, "show.json", data: article)

# After
render(conn, "show.json-api", data: article)
```

The same goes for `index` and `errors`, and for atoms like `:show` in `json`
requests. Responses will have the `application/vnd.api+json` content type, which
needs a little [configuration](README.md#configuration) and a
[view for the format](README.md#phoenix-usage) if you don't have them yet.

### Use `JaSerializer.format` instead of `MySerializer.format`

Pass your serializer as the first argument:

```elixir
# Before
ArticleSerializer.format(article, conn, opts)

# After
JaSerializer.format(ArticleSerializer, article, conn, opts)
```

As before, `conn` and `opts` are optional. Rendering with
`JaSerializer.PhoenixView` is not affected by this.

### Use `serializer` to set a relationship's serializer

```elixir
# Before
has_many :comments, include: CommentSerializer

# After
has_many :comments, serializer: CommentSerializer, include: true
```

### Use `type/2` for dynamic types

```elixir
# Before
def type, do: fn model, _conn -> model.type end

# After
def type(model, _conn), do: model.type
```

### Add `inflex` if your app uses it

JaSerializer no longer depends on Inflex. If your app calls `Inflex` directly,
add it to your dependencies:

```elixir
{:inflex, "~> 2.1"}
```
