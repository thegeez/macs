defmodule MacsWeb.EventController do
  use MacsWeb, :controller

  import Ecto.Query
  
  alias Macs.Calendar
  alias Macs.Calendar.Event
  alias Macs.Calendar.EventSlugChanged

  alias Macs.Calendar.CalendarEvent

  alias Macs.Postings

  plug :allowed_to_create_event when action in [:new_event, :create_event]

  plug :allowed_to_edit_event when action in [:edit,
                                              :update
                                              #, :delete
                                             ]

  def show(conn, %{"event_slug" => event_slug} = params) do
    event = Macs.Repo.get_by(Event, slug: event_slug)

    if event.hidden do
      conn
      |> send_resp(404, "Not found")
    else
      if event do
        event = event
        |> Macs.Repo.preload([:user_calendars, :calendars, :user_joins,
                             :post_tree])

        %{post_tree: %{id: post_tree_id} = post_tree} = event

        root_posts = Postings.root_posts_for_post_tree(post_tree_id, params)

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

  
  def new_event(conn, _params) do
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
      {:ok, _event} ->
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



  def edit(conn, %{"event_slug" => _event_slug}) do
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

  def attend_perform(conn, %{"event_slug" => event_slug}) do
    event = Macs.Repo.get_by!(Event, slug: event_slug)

    %{id: _user} = user = conn.assigns.current_user

    if is_nil(user) do raise "Not allowed" end

    redirect_url = Routes.event_path(conn, :show, event.slug)

    case Calendar.attend_perform_event(event, user) do
      {:ok, _event} ->
        conn
        |> put_flash(:info, "Added the event to your calendar as a performer")
        |> redirect(to: redirect_url)
      {:error, %Ecto.Changeset{} = _changeset} ->
        conn
        |> put_flash(:error, "Could not add the event to your calendar as a performer")
        |> redirect(to: redirect_url)
    end
  end

  def unattend_event(conn, %{"event_slug" => event_slug}) do
    event = Macs.Repo.get_by!(Event, slug: event_slug)

    %{id: _user} = user = conn.assigns.current_user

    redirect_url = Routes.event_path(conn, :show, event.slug)

    case Calendar.unattend_event(event, user) do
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


  def hx_attend_event(conn, %{"event_slug" => event_slug} = params) do
    if !List.keyfind(conn.req_headers, "hx-request", 0) do raise "hx only" end

    # %{"attend_select" => %{"attend_value" => "attend_perform"}, "event_slug" => "20230118_achaean_abelard_acosta_abdul_abelsons_abilene_abram_abbys_acadias_aaliyah_abigail"}

    event = Macs.Repo.get_by!(Event, slug: event_slug)

    %{id: _user} = user = conn.assigns.current_user

    if is_nil(user) do raise "Not allowed" end

    to_attend_val = params["attend_select"]["attend_value"]
    if !to_attend_val do raise "select input value required" end

    case Calendar.set_attend(event, user, to_attend_val) do
      {:ok, {event, calendar_event}} -> # calendar_event might be nil if setting to "NONE" with no existing calendar_event
require Logger
        Logger.warn("set_attend e #{inspect(event)} ce #{inspect(calendar_event)}")


event = event
        |> Macs.Repo.preload([:post_tree])

        calendar_event = if calendar_event && calendar_event.ref_type == CalendarEvent.ref_types.attend_none do
          nil
        else
          calendar_event
        end
        calendar_event = Macs.Repo.preload(calendar_event, [:user, :post_tree])

        event = if calendar_event do
          Map.put(event, :calendar_event, calendar_event)
        else
          event
        end

        conn
        |> put_layout(false)
        |> put_root_layout(false)
        |> render("_block.html", conn: conn, event: event)
        
    {:error, _} ->
        conn
        |> send_resp(500, "Can't send error to select")
    end
  end

end
