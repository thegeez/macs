defmodule MacsWeb.ForumController do
  use MacsWeb, :controller

  alias Macs.Forum
  alias Macs.Forum.Topic

  def index(conn, _params) do
    categories = Forum.list_topic_categories()
    # text(conn, "Welcome to the forum #{inspect(categories)}")
    render(conn, "index.html", categories: categories)
  end

  def show_redirect_slug(conn, %{"category_id" => category_id}) do
    category = Forum.get_topic_category!(category_id)
    redirect(conn, to: Routes.forum_path(conn, :show, category_id, category.slug))
  end

  def show(conn, %{"category_id" => category_id, "category_slug" => category_slug}) do
    category = Forum.get_topic_category!(category_id)

    new_topic_action = if Macs.Forum.TopicCategory.allowed_to_create_topic(category, conn.assigns.current_user) do
      Routes.topic_path(conn, :create)
    end
    
    # TODO should the slug be checked to be correct?
    #text(conn, "Cat id is #{inspect(category_id)}, slug is #{inspect(category_slug)}")
    render(conn, "category.html",
      category: category,
      new_topic_action: new_topic_action
    )
  end

  def new_topic(conn, %{"category_id" => category_id}) do
    category = Forum.get_topic_category!(category_id)
    changeset = Forum.change_topic(%Topic{})
    render(conn, "new_topic.html",
      category: category,
      changeset: changeset)
  end

  def create_topic(conn, %{"category_id" => category_id, "topic" => topic_params}) do
    category = Forum.get_topic_category!(category_id)
    
    topic_params = topic_params
    |> Map.put("created_by_user", conn.assigns.current_user)
    |> Map.put("topic_category_id", category_id)

    # require Logger
    # Logger.warn("HERE?E?E?E?E #{inspect(topic_params)}")
    
    case Forum.create_topic(topic_params) do
      {:ok, topic} ->
        conn
        |> put_flash(:info, "Topic created successfully.")
        |> redirect(to: Routes.topic_path(conn, :show, topic))

      {:error, %Ecto.Changeset{} = changeset} ->
        render(conn, "new_topic.html",
          category: category,
          changeset: changeset)
    end
  end

end
