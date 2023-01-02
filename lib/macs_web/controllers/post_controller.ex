defmodule MacsWeb.PostController do
  use MacsWeb, :controller

  alias Macs.Forum
  alias Macs.Forum.Topic
  alias Macs.Forum.Post


  plug :allowed_to_post_reply when action in [:new_reply, :create_reply]

  plug :assign_parent_post when action in [:new_reply, :create_reply]

  plug :allowed_to_edit_post when action in [:edit, :update, :delete]



  def show(conn, %{"post_id" => post_id}) do
    post = Forum.get_post_for_show!(post_id)
    topic_id = post.topic_id
    topic = Forum.get_topic_for_show!(topic_id)

    if topic.hidden do
      text(conn, "Not allowed")
    else
      render(conn, "show.html",
        topic: topic,
        post: post
      )
    end
      
  end

  # Macs.Repo.all(Macs.Forum.Post)

  def new_reply(conn, params) do
    topic = conn.assigns.topic
    reply_changeset = Ecto.Changeset.change(%Post{}, %{})

    parent_post = conn.assigns.parent_post

    render(conn, "reply.html",
      topic: topic,
      reply_changeset: reply_changeset,
      parent_post: parent_post
    )
  end

  def create_reply(conn, params) do
    user = conn.assigns.current_user

    topic = conn.assigns.topic

    parent_post = conn.assigns.parent_post

    post_params = %{"text" => params["post"]["text"],
                    "topic_id" => topic.id,
                    "parent_post_id" => parent_post && parent_post.id,
                    "user" => user}

    case Forum.create_reply(post_params) do
      {:ok, post} ->
        to_url = Routes.topic_path(conn, :show, post.topic_id, topic.slug, %{page: params["page"]}) <> "#P" <> "#{post.id}"
        conn
        |> put_flash(:info, "Comment created successfully")
        |> redirect(to: to_url)

      {:error, %Ecto.Changeset{} = reply_changeset} ->
        render(conn, "reply.html",
          topic: topic,
          reply_changeset: reply_changeset,
          parent_post: parent_post
        )
    end
  end

  # Also used for TopicController.create_root_post
  def allowed_to_post_reply(conn, _) do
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

  defp assign_parent_post(conn, _) do
    topic = conn.assigns.topic # must be after allowed_to_view/edit
    if parent_id = conn.params["parent_id"] do
      case Forum.get_post_for_show!(parent_id) do
        parent_post when parent_post.topic_id == topic.id ->
          assign(conn, :parent_post, parent_post)
        _ -> conn |> text("invalid parent post id") |> halt()
      end
    else
      conn |> text("invalid parent post id") |> halt()
    end
  end



  def edit(conn, params) do
    topic = conn.assigns.topic
    post = conn.assigns.post

    edit_changeset = Post.edit_changeset(post, params)

    render(conn, "edit.html",
      topic: topic,
      edit_changeset: edit_changeset,
    )
  end

  def update(conn, params) do
    topic = conn.assigns.topic
    post = conn.assigns.post

    post_params = params["post"]

    case Forum.update_post(post, post_params) do
      {:ok, post} ->
        to_url = Routes.post_path(conn, :show, post.id)
        conn
        |> put_flash(:info, "Comment updated successfully")
        |> redirect(to: to_url)
      {:error, %Ecto.Changeset{} = edit_changeset} ->
        render(conn, "edit.html",
          topic: topic,
          edit_changeset: edit_changeset,
        )
    end
  end

  def delete(conn, params) do
    topic = conn.assigns.topic
    post = conn.assigns.post


    {:ok, _post} = Forum.delete_post(post)

    conn
    |> put_flash(:info, "Comment deleted successfully")
    |> redirect(to: Routes.post_path(conn, :show, post.id))
  end


  def allowed_to_edit_post(conn, _) do
    %{"post_id" => post_id} = conn.params
    post = Forum.get_post!(post_id)

    topic = Forum.get_topic_for_show!(post.topic_id) # must be after allowed_to_view

    user = conn.assigns.current_user

    user_is_moderator = false # TODO add this logic here (also in Topic/show)
    
    if !Post.allowed_to_edit_post(post, user, user_is_moderator) || topic.locked || topic.hidden do
      conn
      |> text("Not allowed")
      |> halt()
    else
      conn
      |> assign(:topic, topic)
      |> assign(:post, post)

    end

  end

end
