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

### Use the names from the response in the `fields` option

Strings in `fields` are matched to the names in the response, which follow your
key format. With the default format:

```elixir
# Before
JaSerializer.format(serializer, data, conn, fields: %{"article" => "body_text"})

# After
JaSerializer.format(serializer, data, conn, fields: %{"article" => "body-text"})
```

Names that don't match are ignored, so an old name leaves the field out of the
response without raising. If you convert the values of the `fields` param to
underscores before rendering, remove that and pass them on as they are.

Lists of atoms, eg: `[:body_text]`, don't need to change. Nothing changes with
the `:underscored` key format either.

### Check requests with `fields` for multi-word types

`fields` used to be ignored for multi-word types when it came from params that
went through `JaSerializer.Deserializer`, as `admin-user` becomes `admin_user`.
It was also ignored for string keys when the type is an atom. These responses
had every field and now only have the requested ones, so check that clients ask
for all the fields they use.

If you convert `fields` before rendering to work around this, remove that.
Underscored names no longer match, so keeping it drops multi-word fields from
the response:

```elixir
# Before
fields = Map.new(params["fields"], fn {type, names} ->
  {String.replace(type, "_", "-"), String.replace(names, "-", "_")}
end)

render(conn, "index.json-api", data: users, opts: [fields: fields])

# After
render(conn, "index.json-api", data: users, opts: [fields: params["fields"]])
```

### Replace `safe_atom_list`

`JaSerializer.Builder.Utils.safe_atom_list/1` has been removed. If you call it,
use this instead, keeping in mind that it raises for unknown names:

```elixir
string |> String.split(",") |> Enum.map(&String.to_existing_atom/1)
```

### Add `inflex` if your app uses it

JaSerializer no longer depends on Inflex. If your app calls `Inflex` directly,
add it to your dependencies:

```elixir
{:inflex, "~> 2.1"}
```
