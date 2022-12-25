defmodule MacsWeb.TopicController do
  use MacsWeb, :controller

  alias Macs.Forum
  alias Macs.Forum.Topic
  alias Macs.Forum.Post

  def index(conn, _params) do
    topics = Forum.list_topics()
    render(conn, "index.html", topics: topics)
  end


  def show_redirect_slug(conn, %{"topic_id" => topic_id}) do
    topic = Forum.get_topic!(topic_id)
    redirect(conn, to: Routes.topic_path(conn, :show, topic_id, topic.slug))
  end

  
  def show(conn, %{"topic_id" => topic_id, "topic_slug" => topic_slug}) do
    topic = Forum.get_topic_for_show!(topic_id)
    root_post_changeset = Ecto.Changeset.change(%Post{}, %{})

    # before/after is count of root posts shown
    # posts in tree shape with children

    post_trees = Forum.post_trees_for_topic(topic_id, %{"before" => 22})
    |> Macs.Util.list_to_tree
    
    render(conn, "show.html",
      topic: topic,
      root_post_changeset: root_post_changeset,
      post_trees: post_trees
    )
  end


  def create_root_post(conn, %{"topic_id" => topic_id, "topic_slug" => topic_slug} = params) do
    topic = Forum.get_topic_for_show!(topic_id)

    new_root_post_params = %{"text" => params["post"]["text"],
                             "topic_id" => topic.id,
                             "user" => conn.assigns.current_user}
    
    case Forum.create_root_post(new_root_post_params) do
      {:ok, post} ->
        conn
        |> put_flash(:info, "Post added successfully.")
        |> redirect(to: Routes.topic_path(conn, :show, topic.id, topic.slug, before: post.id))

      {:error, root_post_changeset} ->
        post_trees = Forum.post_trees_for_topic(topic_id, %{})
        |> Macs.Util.list_to_tree
    
        render(conn, "show.html",
          topic: topic,
          root_post_changeset: root_post_changeset,
          post_trees: post_trees
        )
    end


    {:error, root_post_changeset} = Ecto.Changeset.change(%Post{}, %{})

    # before/after is count of root posts shown
    # posts in tree shape with children

    post_trees = Forum.post_trees_for_topic(topic_id, %{})
    |> Macs.Util.list_to_tree
    
    render(conn, "show.html",
      topic: topic,
      root_post_changeset: root_post_changeset,
      post_trees: post_trees
    )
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
