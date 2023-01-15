defmodule MacsWeb.TopicController do
  use MacsWeb, :controller

  alias Macs.Forum
  alias Macs.Forum.Topic

  alias Macs.Postings

  def show_redirect_slug(conn, %{"topic_id" => topic_id} = params) do
    topic = Forum.get_topic!(topic_id)

    redirect(conn, to: Routes.topic_path(conn, :show, topic_id, topic.slug, params))
  end

  def show(conn, %{"topic_id" => topic_id, "topic_slug" => _topic_slug} = params) do
    topic = Forum.get_topic_for_show!(topic_id)

    %{post_tree: %{id: post_tree_id} = post_tree} = topic

    root_posts = Postings.root_posts_for_post_tree(post_tree_id, params)


    if topic.hidden do
      text(conn, "Not allowed")
    else
        render(conn, "show.html",
          topic: topic,
          post_tree: post_tree,
          root_posts: root_posts
        )
    end
  end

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
  
  def edit(conn, %{"topic_id" => _topic_id}) do
    topic = conn.assigns.topic
    changeset = Forum.change_topic_props(topic)
    render(conn, "edit.html", topic: topic, changeset: changeset)
  end

  def update(conn, %{"topic_id" => _topic_id, "topic" => topic_params}) do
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
