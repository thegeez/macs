defmodule MacsWeb.TopicController do
  use MacsWeb, :controller

  alias Macs.Forum
  alias Macs.Forum.Topic
  alias Macs.Forum.Post

  import MacsWeb.PostController, only: [allowed_to_post_reply: 2]
  plug :allowed_to_post_reply when action in [:create_root_post]

  def index(conn, _params) do
    topics = Forum.list_topics()
    render(conn, "index.html", topics: topics)
  end


  def show_redirect_slug(conn, %{"topic_id" => topic_id} = params) do
    topic = Forum.get_topic!(topic_id)
    page_params = if page_param = params["page"] do [page: page_param] else [] end
    locate_params = if locate_param = params["locate"] do [locate: locate_param] else [] end
    params = page_params ++ locate_params
    redirect(conn, to: Routes.topic_path(conn, :show, topic_id, topic.slug, params))
  end


  def show(conn, %{"locate" => locate_post_id, "topic_id" => topic_id, "topic_slug" => topic_slug} = params) do
    # redirect to the topic page with the post in it by setting correct ?page= and #P<post_id>

    per_page = Forum.topic_posts_per_page() # todo from params
    page_n = Forum.page_index_in_topic_for_post(topic_id, locate_post_id, per_page)

    page_params = if page_n == nil || page_n == 1 do [] else [page: page_n] end
    to_url = Routes.topic_path(conn, :show, topic_id, topic_slug, page_params) <> "#P#{locate_post_id}"
    redirect(conn, to: to_url)
  end

  def show(conn, %{"topic_id" => topic_id, "topic_slug" => topic_slug} = params) do
    topic = Forum.get_topic_for_show!(topic_id)
    root_post_changeset = Ecto.Changeset.change(%Post{}, %{})

    page_n = parse_page_n_param(params)
    per_page_n = parse_per_page_n_param(params)

    
    post_trees = Forum.post_trees_for_topic(topic_id, page_n, per_page_n)
    |> Macs.Util.list_to_tree

    if topic.hidden do
      text(conn, "Not allowed")
    else
        render(conn, "show.html",
          topic: topic,
          root_post_changeset: root_post_changeset,
          post_trees: post_trees
        )
    end
  end


  def create_root_post(conn, %{"topic_id" => topic_id, "topic_slug" => topic_slug} = params) do
    # topic = Forum.get_topic_for_show!(topic_id)
    topic = conn.assigns.topic # must be after allowed_to_view/edit

    new_root_post_params = %{"text" => params["post"]["text"],
                             "topic_id" => topic.id,
                             "user" => conn.assigns.current_user}
    
    case Forum.create_root_post(new_root_post_params) do
      {:ok, post} ->
        {page_n, per_page_n} = Forum.last_page_for_topic_after_new_root_post(topic)
        conn
        |> put_flash(:info, "Comment added successfully.")
        |> redirect(to: Routes.topic_path(conn, :show, topic.id, topic.slug, page: page_n, per_page: per_page_n) <> "#P#{post.id}")

      {:error, root_post_changeset} ->
        post_trees = Forum.post_trees_for_topic(topic_id, parse_page_n_param(params), parse_per_page_n_param(params))
        |> Macs.Util.list_to_tree
    
        render(conn, "show.html",
          topic: topic,
          root_post_changeset: root_post_changeset,
          post_trees: post_trees
        )
    end


    {:error, root_post_changeset} = Ecto.Changeset.change(%Post{}, %{})

    post_trees = Forum.post_trees_for_topic(topic_id, parse_page_n_param(params), parse_per_page_n_param(params))
    |> Macs.Util.list_to_tree

    render(conn, "show.html",
      topic: topic,
      root_post_changeset: root_post_changeset,
      post_trees: post_trees
    )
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
      _ -> Macs.Forum.topic_posts_per_page()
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

  def delete(conn, %{"id" => id}) do
    text(conn, "Not allowed")
    # topic = Forum.get_topic!(id)
    # {:ok, _topic} = Forum.delete_topic(topic)

    # conn
    # |> put_flash(:info, "Topic deleted successfully.")
    # |> redirect(to: Routes.topic_path(conn, :index))
  end


end
