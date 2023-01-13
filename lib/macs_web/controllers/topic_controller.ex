defmodule MacsWeb.TopicController do
  use MacsWeb, :controller

  alias Macs.Forum
  alias Macs.Forum.Topic
  alias Macs.Forum.Post

  plug :allowed_to_post_root when action in [:create_root_post]

  def show_redirect_slug(conn, %{"topic_id" => topic_id} = params) do
    topic = Forum.get_topic!(topic_id)
    # todo just pass all query params?
    page_params = if page_param = params["page"] do [page: page_param] else [] end
    redirect(conn, to: Routes.topic_path(conn, :show, topic_id, topic.slug, params))
  end

  def show(conn, %{"topic_id" => topic_id, "topic_slug" => topic_slug} = params) do
    topic = Forum.get_topic_for_show!(topic_id)
    root_post_changeset = Ecto.Changeset.change(%Post{}, %{})

    page_n = parse_page_n_param(params)
    per_page_n = parse_per_page_n_param(params)

    %{post_tree: %{id: post_tree_id} = post_tree} = topic

    root_posts = Forum.root_posts_for_post_tree(post_tree_id, page_n, per_page_n)


    if topic.hidden do
      text(conn, "Not allowed")
    else
        render(conn, "show.html",
          topic: topic,
          root_post_changeset: root_post_changeset,
          post_tree: post_tree,
          root_posts: root_posts
        )
    end
  end

  def allowed_to_post_root(conn, _) do
    %{"topic_id" => topic_id} = conn.params
    user = conn.assigns.current_user
    topic = Forum.get_topic_for_show!(topic_id)

    if !Topic.allowed_to_post_reply(topic, user) do
      conn
      |> text("Not allowed")
      |> halt()
    else
      assign(conn, :topic, topic)
    end

  end


  def create_root_post(conn, %{"topic_id" => topic_id, "topic_slug" => topic_slug} = params) do
    topic = conn.assigns.topic # must be after allowed_to_view/edit

    post_tree = topic.post_tree

    post_tree_id = post_tree.id

    new_root_post_params = %{"text" => params["post"]["text"],
                             "post_tree_id" => post_tree_id,
                             "user" => conn.assigns.current_user}

    case Forum.create_root_post(new_root_post_params) do
      {:ok, post} ->
        {page_n, per_page_n} = Forum.last_page_for_post_tree_after_new_root_post(post_tree)
        conn
        |> put_flash(:info, "Comment added successfully.")
        |> redirect(to: Routes.topic_path(conn, :show, topic.id, topic.slug, page: page_n, per_page: per_page_n) <> "#P#{post.id}")

      {:error, root_post_changeset} ->
        root_posts = Forum.root_posts_for_post_tree(post_tree_id, parse_page_n_param(params), parse_per_page_n_param(params))

        render(conn, "show.html",
          topic: topic,
          root_post_changeset: root_post_changeset,
          post_tree: post_tree,
          root_posts: root_posts
        )
    end
  end


  defp parse_page_n_param(params) do
    try do
      String.to_integer(params["page"])
    rescue
      _ -> 1
    end
  end

  defp parse_per_page_n_param(params) do
    try do
      String.to_integer(params["per_page"])
    rescue
      _ -> Macs.Forum.post_tree_posts_per_page()
    end
  end

  
  # Macs.Repo.all(Macs.Forum.Post)

  def plug_allowed_to_edit_topic(conn, _) do
    user_is_moderator = false # TODO add logic here

    %{"topic_id" => topic_id} = conn.params
    topic = Forum.get_topic!(topic_id)

    user = conn.assigns.current_user
    
    if !Topic.allowed_to_edit_topic(topic, user, user_is_moderator) do
      conn
      |> text("Not allowed")
      |> halt()
    else
      conn
      |> assign(:topic, topic)
    end
  end

  plug :plug_allowed_to_edit_topic when action in [:edit, :update]
  
  def edit(conn, %{"topic_id" => id}) do
    topic = conn.assigns.topic
    changeset = Forum.change_topic_props(topic)
    render(conn, "edit.html", topic: topic, changeset: changeset)
  end

  def update(conn, %{"topic_id" => id, "topic" => topic_params}) do
    topic = conn.assigns.topic

    case Forum.update_topic_props(topic, topic_params) do
      {:ok, topic} ->
        conn
        |> put_flash(:info, "Topic updated successfully.")
        |> redirect(to: Routes.topic_path(conn, :show, topic))

      {:error, %Ecto.Changeset{} = changeset} ->
        render(conn, "edit.html", topic: topic, changeset: changeset)
    end
  end

end
