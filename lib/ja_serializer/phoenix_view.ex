defmodule JaSerializer.PhoenixView do
  @moduledoc """
  Use in a Phoenix view module to render jsonapi.org spec json.

  Defines `render/2` for the `index.json-api`, `show.json-api` and
  `errors.json-api` templates. This is all Phoenix needs to render a view, so
  neither the `phoenix_view` package nor Ecto is required.

  See JaSerializer.Serializer for documentation on defining your serializer.

  ## Usage example

  Tell your controllers to use the "View" suffix for the `json-api` format, so
  that `ArticleController` renders `ArticleView`. In a generated Phoenix app this
  is in the `controller` function of `lib/phoenix_example_web.ex`:

      use Phoenix.Controller, formats: [:html, :json, "json-api": "View"]

  Then define the view and controller:

      defmodule PhoenixExampleWeb.ArticleView do
        use JaSerializer.PhoenixView

        attributes [:title]

        has_many :comments,
          serializer: PhoenixExampleWeb.CommentView,
          include: false,
          identifiers: :when_included
      end

      defmodule PhoenixExampleWeb.ArticleController do
        use PhoenixExampleWeb, :controller

        def index(conn, _params) do
          render conn, "index.json-api", data: Repo.all(Article)
        end

        def show(conn, %{"id" => id}) do
          article = Repo.get(Article, id) |> Repo.preload([:comments])
          render conn, "show.json-api", data: article,
            opts: [include: "comments"]
        end

        def create(conn, %{"data" => %{"attributes" => attrs}}) do
          changeset = Article.changeset(%Article{}, attrs)
          case Repo.insert(changeset) do
            {:ok, article} ->
              conn
              |> put_status(201)
              |> render("show.json-api", data: article)
            {:error, changeset} ->
              conn
              |> put_status(422)
              |> render(:errors, data: changeset)
          end
        end
      end

  """

  @doc false
  defmacro __using__(opts \\ []) do
    quote do
      use JaSerializer, unquote(opts)

      def render("index.json-api", data) do
        JaSerializer.PhoenixView.render(__MODULE__, data)
      end

      def render("show.json-api", data) do
        JaSerializer.PhoenixView.render(__MODULE__, data)
      end

      def render("errors.json-api", data) do
        JaSerializer.PhoenixView.render_errors(data)
      end
    end
  end

  @doc """
  Extracts the data and opts from the keyword list passed to render and returns
  result of formatting.
  """
  def render(serializer, data) do
    struct = fetch_data!(data)
    JaSerializer.format(serializer, struct, data[:conn], data[:opts] || [])
  end

  @doc """
  Extracts the errors and opts from the data passed to render and returns
  result of formatting.

  `data` is expected to be either an invalid `Ecto.Changeset` or preformatted
  errors as described in `JaSerializer.ErrorSerializer`.
  """
  def render_errors(data) do
    errors = data[:data] || data[:errors]

    errors
    |> error_serializer
    |> apply(:format, [errors, data[:conn], data[:opts]])
  end

  defp error_serializer(%{__struct__: Ecto.Changeset}) do
    JaSerializer.EctoErrorSerializer
  end

  defp error_serializer(_) do
    JaSerializer.ErrorSerializer
  end

  defp fetch_data!(assigns) do
    case Access.fetch(assigns, :data) do
      {:ok, data} ->
        data

      :error ->
        raise ArgumentError,
              "expected the resource to be passed to render as `:data`, eg: " <>
                "render(conn, \"show.json-api\", data: article)"
    end
  end
end
