defmodule MacsWeb.PostController do
  use MacsWeb, :controller

  alias Macs.Forum.Topic

  alias Macs.Postings

  alias Macs.Postings.Post
  alias Macs.Postings.PostTree

  alias Macs.Calendar.Event

  plug :allowed_to_post_reply when action in [:new_reply, :create_reply]

  plug :allowed_to_edit_post when action in [:edit, :update, :delete]

  plug :allowed_to_post_root when action in [:create_root_post]

  defp to_url_post_context(conn, post, page_params) do

    post = post
    |> Macs.Repo.preload([post_tree: [:topic, :event, :calendar_event]])

    post_tree = post.post_tree

    post_id = post.id

    to_url = cond do
      topic = post_tree.topic ->
        %{id: topic_id, slug: topic_slug} = topic
        Routes.topic_path(conn, :show, topic_id, topic_slug, page_params) <> "#P#{post_id}"

      event = post_tree.event ->
        %{slug: event_slug} = event
        Routes.event_path(conn, :show, event_slug, page_params) <> "#P#{post_id}"

      calendar_event = post_tree.calendar_event ->
        #Routes.profile_path(conn, :show, calendar_event.user.username, page_params) <> "#P#{post_id}"
        Routes.post_path(conn, :show_post_tree, post_tree.id, page_params) <> "#P#{post_id}"

      true -> Routes.post_path(conn, :show, post_id)
    end

    to_url
  end

  def locate(conn, %{"post_id" => post_id}) do
    # find the post in its context
    post = Postings.get_post_for_show!(post_id)

    per_page = Postings.post_tree_posts_per_page() # todo from params
    page_n = Postings.page_index_in_post_tree_for_post(post.post_tree_id, post.id, per_page)

    page_params = if page_n == nil || page_n == 1 do [] else [page: page_n] end

    to_url = to_url_post_context(conn, post, page_params)

    redirect(conn, to: to_url)
  end


  def show(conn, %{"post_id" => post_id}) do
    post = Postings.get_post_for_show!(post_id)

    # TODO make post is_hidden virtual field filled in get_post_for_show
    topic = post.post_tree.topic

    if topic && topic.hidden do
      text(conn, "Not allowed")
    else
      if hx_request = List.keyfind(conn.req_headers, "hx-request", 0) do
        conn
        |> put_layout(false)
        |> put_root_layout(false)
        |> put_view(MacsWeb.PostTreeView)
        |> render("post.html",
        post: post,
        allowed_to_post: true,
        no_nested_children: true
        )
      else
          render(conn, "show.html",
            post: post,
            allowed_to_post: Macs.Postings.PostTree.allowed_to_post_reply_for_post(post, conn.assigns.current_user)
          )
      end
    end
  end

  # Macs.Repo.all(Macs.Forum.Post)

  def new_reply(conn, _params) do
    reply_changeset = Ecto.Changeset.change(%Post{}, %{})

    parent_post = conn.assigns.parent_post

    if hx_request = List.keyfind(conn.req_headers, "hx-request", 0) do
      conn
      |> put_layout(false)
      |> put_root_layout(false)
      |> put_view(MacsWeb.PostTreeView)
      |> render("reply_hx.html",
      reply_changeset: reply_changeset,
      reply_action: Routes.post_path(conn, :create_reply, parent_post.id),
      parent_post: parent_post
      )
    else
      raise "hx only"
    end
  end

  def create_reply(conn, params) do
    hx_request = List.keyfind(conn.req_headers, "hx-request", 0)

    if !hx_request do raise "hx only" end
    
    user = conn.assigns.current_user

    parent_post = conn.assigns.parent_post

    post_params = %{"text" => params["post"]["text"],
                    "post_tree_id" => parent_post.post_tree_id,
                    "parent_post_id" => parent_post.id,
                    "user" => user}

    case Postings.create_reply(post_params) do
      {:ok, post} ->
        post = Postings.get_post_for_show!(post.id)

        # the hx-target & hx-swap on the form are needed to make the scroll down for the newly appended leaf post to work, can't make hx-swap-oob and set_resp_header retarget/reswap work with those settings
        conn
        |> html(
          Enum.join([Phoenix.View.render_to_string(MacsWeb.PostTreeView, "post.html", conn: conn, post: post, allowed_to_post: true),
                     Phoenix.View.render_to_string(MacsWeb.PostTreeView, "post.html", conn: conn, post: parent_post, allowed_to_post: true, no_nested_children: true)
                     |> String.replace_prefix("<div ", "<div hx-swap-oob=\"innerHTML\" ")
                    ])
        )

      {:error, %Ecto.Changeset{} = reply_changeset} ->

        conn
        |> put_resp_header("hx-retarget", "#post_reply_#{ parent_post.id }")
        |> put_resp_header("hx-reswap", "outerHTML")
        |> put_layout(false)
        |> put_root_layout(false)
        |> put_view(MacsWeb.PostTreeView)
        |> render("reply_hx.html",
        reply_changeset: reply_changeset,
        reply_action: Routes.post_path(conn, :create_reply, parent_post.id),
        parent_post: parent_post
        )
    end
  end


  # Also used for TopicController.create_root_post
  def allowed_to_post_reply(conn, _) do
    %{"parent_post_id" => parent_post_id} = conn.params
    user = conn.assigns.current_user
    parent_post = Postings.get_post_for_show!(parent_post_id)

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

    if hx_request = List.keyfind(conn.req_headers, "hx-request", 0) do
      conn
      |> put_root_layout(false)
      |> put_layout(false)
      |> put_view(MacsWeb.PostTreeView)
      |> render("edit_hx.html",
      edit_changeset: edit_changeset,
      edit_action: Routes.post_path(conn, :update, post.id),
      post: post
      )

    else
      raise "hx support only"
    end
  end

  def update(conn, params) do
    hx_request = List.keyfind(conn.req_headers, "hx-request", 0)

    if !hx_request do raise "hx only" end
    
    post = conn.assigns.post

    post_params = params["post"]

    case Postings.update_post(post, post_params) do
      {:ok, post} ->
        {"hx-current-url", hx_current_url} = List.keyfind(conn.req_headers, "hx-current-url", 0)

        # hx_current_url might be http://<host>/postings/post/<ID>
        show_post_path = Routes.post_path(conn, :show, post.id) # "/postings/post/<ID>

        if String.ends_with?(hx_current_url, show_post_path) do
          # when editing inline on the single post page, reload to page to include the edit in the list of edits
          conn
          |> put_flash(:info, "Comment has been updated") # TODO figure out why flash msg is not shown :/
          |> put_resp_header("HX-Refresh", "true")
          #|> put_resp_header("HX-Redirect", show_post_path)
          |> text("edit success")
        else
          post = Postings.get_post_for_show!(post.id) # need to set new text in markdown field!

          
          conn
          |> put_layout(false)
          |> put_root_layout(false)
          |> put_view(MacsWeb.PostTreeView)
          |> render("post.html", conn: conn, post: post, allowed_to_post: true, no_nested_children: true)
        end
      {:error, %Ecto.Changeset{} = edit_changeset} ->
        conn
        |> put_root_layout(false)
        |> put_layout(false)
        |> put_view(MacsWeb.PostTreeView)
        |> render("edit_hx.html",
        edit_changeset: edit_changeset,
        edit_action: Routes.post_path(conn, :update, post.id),
        post: post
        )
    end
  end

  def delete(conn, _params) do
    post = conn.assigns.post

    {:ok, post} = Postings.delete_post(post)

    if hx_request = List.keyfind(conn.req_headers, "hx-request", 0) do

      conn
      |> put_layout(false)
      |> put_root_layout(false)
      |> put_view(MacsWeb.PostTreeView)
      |> render("post.html", conn: conn, post: post, allowed_to_post: true, no_nested_children: true)

    else
      conn
      |> put_flash(:info, "Comment deleted successfully")
      |> redirect(to: Routes.post_path(conn, :show, post.id))
    end
  end


  def allowed_to_edit_post(conn, _) do
    %{"post_id" => post_id} = conn.params
    post = Postings.get_post_for_show!(post_id)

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

  def create_root_post(conn, %{"post_tree_id" => _post_tree_id} = params) do
    post_tree = conn.assigns.post_tree # must be after allowed_to_view/edit

    post_tree_id = post_tree.id

    new_root_post_params = %{"text" => params["post"]["text"],
                             "post_tree_id" => post_tree_id,
                             "user" => conn.assigns.current_user}


    
    case Postings.create_root_post(new_root_post_params, post_tree) do
      {:ok, post, page_params} ->

        hx_request = List.keyfind(conn.req_headers, "hx-request", 0)

        conn = conn
        |> put_flash(:info, "Comment added successfully.")

        to_url = if hx_request do
          page_params = Map.put(page_params, "hx-after-new-root-post", "true")

          conn
          |> redirect(to: Routes.post_path(conn, :show_post_tree, post_tree.id, page_params))
        else
          conn
          |> redirect(to: Routes.post_path(conn, :show, post.id, page_params))
        end

      {:error, root_post_changeset} ->

        # pass root_post_changeset into post_tree.html
        conn = Map.update(conn, :assigns, %{}, fn assigns -> Map.put(assigns, :root_post_changeset, root_post_changeset) end)

        cond do

          calendar_event = post_tree.calendar_event ->
            conn
            |> put_view(MacsWeb.PostTreeView)
            |> show_post_tree(Map.merge(params, %{
                      "post_tree_id" => post_tree.id}))

          true -> raise "Extend create_root_post with render on error for this type"
        end
    end
  end

  defp allowed_to_post_root(conn, _) do
    %{"post_tree_id" => post_tree_id} = conn.params
    user = conn.assigns.current_user

    post_tree = Macs.Repo.get!(PostTree, post_tree_id)
    |> Macs.Repo.preload([:topic, :event, calendar_event: [:event]])

    allowed = PostTree.allowed_to_post_for_post_tree(post_tree, user)

    if !allowed do
      conn
      |> text("Not allowed")
      |> halt()
    else
      assign(conn, :post_tree, post_tree)
    end

  end

  def show_post_tree(conn, %{"post_tree_id" => post_tree_id} = params) do
    hx_request = List.keyfind(conn.req_headers, "hx-request", 0)

    post_tree = Macs.Repo.get!(Macs.Postings.PostTree, post_tree_id)

    %{id: post_tree_id} = post_tree

    root_posts = Postings.root_posts_for_post_tree(post_tree_id, params)

    conn = if hx_request do
      conn = conn
      |> put_layout(false)
      |> put_root_layout(false)

      # scroll to bottom where new root post is, but not when navigation through pagination
      conn = if params["hx-after-new-root-post"] do
        conn |> put_resp_header("hx-reswap", "innerHTML show:bottom")
      else
        conn
      end
      conn
    else
      conn
    end

    conn
    |> put_view(MacsWeb.PostTreeView)
    |> render("post_tree.html",
    hx_request: hx_request,
    post_tree: post_tree,
    root_posts: root_posts,
    post_form_action: Routes.post_path(conn, :create_root_post, post_tree_id, Map.take(conn.query_params, ["page", "per_page"]))
    )
  end
  
end
