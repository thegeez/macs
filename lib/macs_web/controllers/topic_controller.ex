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
    redirect(conn, to: Routes.topic_path(conn, :show, topic_id, topic.slug, page_params))
  end

  
  def show(conn, %{"topic_id" => topic_id, "topic_slug" => topic_slug} = params) do
    topic = Forum.get_topic_for_show!(topic_id)
    root_post_changeset = Ecto.Changeset.change(%Post{}, %{})

    page_n = parse_page_n_param(params)

    post_trees = Forum.post_trees_for_topic(topic_id, page_n)
    |> Macs.Util.list_to_tree


    render(conn, "show.html",
      topic: topic,
      root_post_changeset: root_post_changeset,
      post_trees: post_trees
    )
  end


  def create_root_post(conn, %{"topic_id" => topic_id, "topic_slug" => topic_slug} = params) do
    # topic = Forum.get_topic_for_show!(topic_id)
    topic = conn.assigns.topic # must be after allowed_to_view/edit

    new_root_post_params = %{"text" => params["post"]["text"],
                             "topic_id" => topic.id,
                             "user" => conn.assigns.current_user}
    
    case Forum.create_root_post(new_root_post_params) do
      {:ok, post} ->
        page_n = Forum.last_page_for_topic_after_new_root_post(topic)
        conn
        |> put_flash(:info, "Comment added successfully.")
        |> redirect(to: Routes.topic_path(conn, :show, topic.id, topic.slug, page: page_n))

      {:error, root_post_changeset} ->
        post_trees = Forum.post_trees_for_topic(topic_id, parse_page_n_param(params))
        |> Macs.Util.list_to_tree
    
        render(conn, "show.html",
          topic: topic,
          root_post_changeset: root_post_changeset,
          post_trees: post_trees
        )
    end


    {:error, root_post_changeset} = Ecto.Changeset.change(%Post{}, %{})

    post_trees = Forum.post_trees_for_topic(topic_id, parse_page_n_param(params))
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
  
  # Macs.Repo.all(Macs.Forum.Post)

  def edit(conn, %{"id" => id}) do
    topic = Forum.get_topic!(id)
    changeset = Forum.change_topic(topic)
    render(conn, "edit.html", topic: topic, changeset: changeset)
  end

  def update(conn, %{"id" => id, "topic" => topic_params}) do
    topic = Forum.get_topic!(id)

    case Forum.update_topic(topic, topic_params) do
      {:ok, topic} ->
        conn
        |> put_flash(:info, "Topic updated successfully.")
        |> redirect(to: Routes.topic_path(conn, :show, topic))

      {:error, %Ecto.Changeset{} = changeset} ->
        render(conn, "edit.html", topic: topic, changeset: changeset)
    end
  end

  def delete(conn, %{"id" => id}) do
    topic = Forum.get_topic!(id)
    {:ok, _topic} = Forum.delete_topic(topic)

    conn
    |> put_flash(:info, "Topic deleted successfully.")
    |> redirect(to: Routes.topic_path(conn, :index))
  end


end
