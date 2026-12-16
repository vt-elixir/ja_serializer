# Upgrade Guide

## Upgrading from 0.x to 1.0

### Use `JaSerializer.format` instead of `MySerializer.format`

Pass your serializer as the first argument:

```elixir
# Before
ArticleSerializer.format(article, conn, opts)

# After
JaSerializer.format(ArticleSerializer, article, conn, opts)
```

As before, `conn` and `opts` are optional. If you render with
`JaSerializer.PhoenixView`, there is nothing to change.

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
