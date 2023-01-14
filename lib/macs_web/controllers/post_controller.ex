defmodule MacsWeb.PostController do
  use MacsWeb, :controller

  alias Macs.Forum
  alias Macs.Forum.Topic
  alias Macs.Forum.Post
  alias Macs.Forum.PostTree

  plug :allowed_to_post_reply when action in [:new_reply, :create_reply]

  plug :allowed_to_edit_post when action in [:edit, :update, :delete]


  defp to_url_post_context(conn, post, page_params) do
    post_id = post.id

    post = post
    |> Macs.Repo.preload([post_tree: [:topic, :event]])

    to_url = cond do
      topic = post.post_tree.topic ->
        %{id: topic_id, slug: topic_slug} = topic
        Routes.topic_path(conn, :show, topic_id, topic_slug, page_params) <> "#P#{post_id}"

      event = post.post_tree.event ->
        %{slug: event_slug} = event
        Routes.event_path(conn, :show, event_slug, page_params) <> "#P#{post_id}"

      true -> Routes.post_path(conn, :show, post_id)
    end

    to_url
  end

  def locate(conn, %{"post_id" => post_id} = params) do
    # find the post in its context
    post = Forum.get_post_for_show!(post_id)

    per_page = Forum.post_tree_posts_per_page() # todo from params
    page_n = Forum.page_index_in_post_tree_for_post(post.post_tree_id, post.id, per_page)

    page_params = if page_n == nil || page_n == 1 do [] else [page: page_n] end
    to_url = to_url_post_context(conn, post, page_params)

    redirect(conn, to: to_url)
  end
  

  def show(conn, %{"post_id" => post_id}) do
    post = Forum.get_post_for_show!(post_id)

    # TODO make post is_hidden virtual field filled in get_post_for_show
    topic = post.post_tree.topic

    if topic && topic.hidden do
      text(conn, "Not allowed")
    else
      render(conn, "show.html",
        post: post
      )
    end
  end

  # Macs.Repo.all(Macs.Forum.Post)

  def new_reply(conn, params) do
    reply_changeset = Ecto.Changeset.change(%Post{}, %{})

    parent_post = conn.assigns.parent_post

    render(conn, "reply.html",
      reply_changeset: reply_changeset,
      parent_post: parent_post
    )
  end

  def create_reply(conn, params) do
    user = conn.assigns.current_user

    parent_post = conn.assigns.parent_post

    post_params = %{"text" => params["post"]["text"],
                    "post_tree_id" => parent_post.post_tree_id,
                    "parent_post_id" => parent_post && parent_post.id,
                    "user" => user}

    case Forum.create_reply(post_params) do
      {:ok, post} ->
        conn
        |> put_flash(:info, "Comment created successfully")
        |> locate(%{"post_id" => post.id})

      {:error, %Ecto.Changeset{} = reply_changeset} ->
        render(conn, "reply.html",
          reply_changeset: reply_changeset,
          parent_post: parent_post
        )
    end
  end

  # Also used for TopicController.create_root_post
  def allowed_to_post_reply(conn, _) do
    %{"parent_post_id" => parent_post_id} = conn.params
    user = conn.assigns.current_user
    parent_post = Forum.get_post_for_show!(parent_post_id)

    if !PostTree.allowed_to_post_reply_for_post(parent_post, user) do
      conn
      |> text("Not allowed")
      |> halt()
    else
      assign(conn, :parent_post, parent_post)
    end

  end

  def edit(conn, params) do
    post = conn.assigns.post

    edit_changeset = Post.edit_changeset(post, params)

    if !Ecto.assoc_loaded?(post.post_tree.topic) do raise "post needs post.post_tree.topic preloaded (might be nil be should be loaded)" end
    
    render(conn, "edit.html",
      edit_changeset: edit_changeset,
    )
  end

  def update(conn, params) do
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
          edit_changeset: edit_changeset)
    end
  end

  def delete(conn, params) do
    post = conn.assigns.post

    {:ok, _post} = Forum.delete_post(post)

    conn
    |> put_flash(:info, "Comment deleted successfully")
    |> redirect(to: Routes.post_path(conn, :show, post.id))
  end


  def allowed_to_edit_post(conn, _) do
    %{"post_id" => post_id} = conn.params
    post = Forum.get_post_for_show!(post_id)

    topic = post.post_tree.topic
    
    user = conn.assigns.current_user

    user_is_moderator = false # TODO add this logic here (also in Topic/show)
    
    if !Post.allowed_to_edit_post(post, user, user_is_moderator) || (topic && topic.locked) || (topic && topic.hidden) do
      conn
      |> text("Not allowed")
      |> halt()
    else
      conn
      |> assign(:post, post)

    end

  end

end
