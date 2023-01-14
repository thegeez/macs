defmodule MacsWeb.EventController do
  use MacsWeb, :controller

  alias Macs.Calendar
  alias Macs.Calendar.Event
  alias Macs.Calendar.EventSlugChanged

  alias Macs.Forum

  plug :allowed_to_create_event when action in [:new_event, :create_event]

  plug :allowed_to_edit_event when action in [:edit,
                                              :update
                                              #, :delete
                                             ]

  plug :allowed_to_post_root when action in [:create_root_post]

  def show(conn, %{"event_slug" => event_slug} = params) do
    event = Macs.Repo.get_by(Event, slug: event_slug)

    if event do
      event = event
      |> Macs.Repo.preload([:user_calendars, :calendars, :user_joins,
                           :post_tree])

      %{post_tree: %{id: post_tree_id} = post_tree} = event

      root_posts = Forum.root_posts_for_post_tree(post_tree_id, params)

      render(conn, "show.html",
        event: event,
        post_tree: post_tree,
        root_posts: root_posts
      )
    else
      %{slug_after: new_slug} = Macs.Repo.get_by!(EventSlugChanged, slug_before: event_slug) # not found exception if also not found by old slug
      conn
      |> put_flash(:info, "This event has a new url")
      |> redirect(to: Routes.event_path(conn, :show, new_slug))
    end
  end


  def allowed_to_create_event(conn, _) do
    user = conn.assigns.current_user

    if !user do
      conn
      |> text("Not allowed")
      |> halt()
    else
      conn
    end

  end

  
  def new_event(conn, params) do
    changeset = Event.create_event_changeset(%Event{}, %{})
    |> Ecto.Changeset.change(%{post_on_frontpage_calendar: true})
    
    render(conn, "new.html",
      changeset: changeset,
      action: Routes.event_path(conn, :create_event))
  end

  def create_event(conn, params) do
    %{"event" => event_params} = params

    event_params = Map.put(event_params, "created_by_user_id", conn.assigns.current_user.id)

    case Calendar.create_event(event_params) do
      {:ok, event} ->
        #text(conn, "TODO post ok #{inspect(event)}")
        redirect(conn, to: Routes.profile_path(conn, :show, conn.assigns.current_user.username))
      {:error, changeset} ->
        render(conn, "new.html",
          changeset: changeset,
          action: Routes.event_path(conn, :create_event))
    end
  end


  def allowed_to_edit_event(conn, _) do
    %{"event_slug" => event_slug} = conn.params

    user = conn.assigns.current_user

    event = Macs.Repo.get_by!(Event, slug: event_slug)

    if !Event.user_can_edit(user, event) do
      conn
      |> text("Not allowed")
      |> halt()
    else
      event = Calendar.event_fill_post_on_frontpage_calendar(event)

      conn
      |> assign(:event, event)

    end

  end



  def edit(conn, %{"event_slug" => _event_slug} = params) do
    event = conn.assigns.event

    changeset = Ecto.Changeset.change(event)

    action = Routes.event_path(conn, :update, event.slug)

    render(conn, "edit.html",
      event: event,
      changeset: changeset,
      action: action)
  end

  def update(conn, %{"event_slug" => _event_slug} = params) do
    event = conn.assigns.event

    %{"event" => event_params} = params

    case Calendar.update_event(event, event_params) do
      {:ok, event} ->
        redirect(conn, to: Routes.event_path(conn, :show, event.slug))
      {:error, %Ecto.Changeset{} = changeset} ->
        action = Routes.event_path(conn, :update, event.slug)
        render(conn, "edit.html",
          event: event,
          changeset: changeset,
          action: action)
    end
  end

  def join_perform(conn, %{"event_slug" => event_slug} = params) do
    event = Macs.Repo.get_by!(Event, slug: event_slug)

    %{id: user_id} = user = conn.assigns.current_user

    redirect_url = Routes.event_path(conn, :show, event.slug)
    
    case Calendar.join_perform_event(event, user) do
      {:ok, event} ->
        conn
        |> put_flash(:info, "Added the event to your calendar as a performer")
        |> redirect(to: redirect_url)
      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Could not add the event to your calendar as a performer")
        |> redirect(to: redirect_url)
    end
  end

  def unjoin_event(conn, %{"event_slug" => event_slug} = params) do
    event = Macs.Repo.get_by!(Event, slug: event_slug)

    %{id: user_id} = user = conn.assigns.current_user

    redirect_url = Routes.event_path(conn, :show, event.slug)
    
    case Calendar.unjoin_event(event, user) do
      {1, _} ->
        conn
        |> put_flash(:info, "Removed you from the event")
        |> redirect(to: redirect_url)
      _ ->
        conn
        |> put_flash(:error, "Could not remove you from the event")
        |> redirect(to: redirect_url)
    end
  end


  def create_root_post(conn, %{"event_slug" => _event_slug} = params) do
    event = conn.assigns.event # must be after allowed_to_view/edit

    post_tree = event.post_tree

    case MacsWeb.PostTree.create_root_post(conn, params, post_tree) do
      {:ok, post, %{page_n: page_n, per_page_n: per_page_n}} ->
        conn
        |> put_flash(:info, "Comment added successfully.")
        |> redirect(to: Routes.event_path(conn, :show, event.slug, page: page_n, per_page: per_page_n) <> "#P#{post.id}")

      {:error, root_post_changeset, root_posts} ->
        render(conn, "show.html",
          event: event,
          root_post_changeset: root_post_changeset,
          post_tree: post_tree,
          root_posts: root_posts
        )
    end
  end

  defp allowed_to_post_root(conn, _) do
    %{"event_slug" => event_slug} = conn.params
    user = conn.assigns.current_user

    event = Macs.Repo.get_by!(Event, slug: event_slug)
    |> Macs.Repo.preload([:post_tree])
    
    if !Event.allowed_to_post_reply(event, user) do
      conn
      |> text("Not allowed")
      |> halt()
    else
      assign(conn, :event, event)
    end

  end

  
end
