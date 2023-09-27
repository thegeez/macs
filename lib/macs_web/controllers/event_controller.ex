defmodule MacsWeb.EventController do
  use MacsWeb, :controller

  import Ecto.Query
  
  alias Macs.Calendar
  alias Macs.Calendar.Event
  alias Macs.Calendar.EventSlugChanged

  alias Macs.Calendar.CalendarEvent

  alias Macs.Postings

  plug :allowed_to_create_event when action in [:new_event, :create_event,
                                                :new_event_from_existing, :create_event_from_existing]

  plug :allowed_to_edit_event when action in [:edit,
                                              :update,
                                              :delete,
                                              :new_event_from_existing
                                             ]

  def show(conn, %{"event_slug" => event_slug} = params) do
    maybe_user = conn.assigns.current_user

    event = Macs.Calendar.event_for_show(event_slug, maybe_user)

    if event do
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
    |> Ecto.Changeset.change(%{post_on_frontpage_calendar: true,
                               tags_join: "improv,standup,show,class"})

    render(conn, "new.html",
      conn: conn,
      changeset: changeset,
      action: Routes.event_path(conn, :create_event),
      upload_center_url: Routes.upload_path(conn, :center)
    )
  end

  def new_event_from_existing(conn, %{"event_slug" => _event_slug} = params) do

    existing_event = conn.assigns.event

    changeset = Ecto.Changeset.change(existing_event)

    conn
    |> put_flash(:info, "Create a new event with data pre-filled from the existing event: #{ existing_event.title } on #{ String.slice(to_string(existing_event.event_date), 0, 10) }")
    |> render("new.html",
      changeset: changeset,
      action: Routes.event_path(conn, :create_event_from_existing, existing_event.slug),
      upload_center_url: Routes.upload_path(conn, :center)
    )
  end

  def create_event_from_existing(conn, params) do
    # prefilled new.html will do a put, so this is a separate action
    create_event(conn, params)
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
          action: Routes.event_path(conn, :create_event),
          upload_center_url: Routes.upload_path(conn, :center)
        )
    end
  end


  def allowed_to_edit_event(conn, _) do
    %{"event_slug" => event_slug} = conn.params

    user = conn.assigns.current_user

    event = Macs.Repo.get_by!(Event, slug: event_slug)
    |> Macs.Repo.preload([:tags])

    if !Event.user_can_edit(user, event) do
      conn
      |> text("Not allowed")
      |> halt()
    else
      event = event
      |> Calendar.event_fill_post_on_frontpage_calendar
      |> Calendar.event_fill_tags_join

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
      action: action,
      upload_center_url: Routes.upload_path(conn, :center)
    )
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
          action: action,
          upload_center_url: Routes.upload_path(conn, :center)
        )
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

        event = event
        |> Macs.Repo.preload([:post_tree, created_by_user: Macs.Accounts.user_q_id_username])
        
        calendar_event = if calendar_event && calendar_event.ref_type == CalendarEvent.ref_types.attend_none do
          nil
        else
          calendar_event
        end
        calendar_event = Macs.Repo.preload(calendar_event, [:post_tree, user: Macs.Accounts.user_q_id_username])
        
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


  def hx_show_attendees(conn, %{"event_slug" => event_slug}) do
    if !List.keyfind(conn.req_headers, "hx-request", 0) do raise "hx only" end

    event = Macs.Repo.get_by(Event, slug: event_slug)

    attendees_by_ref_type = Macs.Calendar.CalendarEvent
    |> where([ce], ce.event_id == ^event.id)
    |> where([ce], ce.ref_type != ^Macs.Calendar.CalendarEvent.ref_types.root)
    |> where([ce], ce.ref_type != ^Macs.Calendar.CalendarEvent.ref_types.attend_none)
    |> join(:left, [ce], u in assoc(ce, :user))
    |> order_by([ce, u], asc: ce.ref_type, asc: u.username)
    |> select([ce, u], {ce.ref_type, u.username})
    |> Macs.Repo.all
    |> Enum.group_by(fn {ref_type, username} -> ref_type end, fn {ref_type, username} -> username end)

    conn
    |> put_layout(false)
    |> put_root_layout(false)
    |> render("_attendees.html", conn: conn, event: event, attendees_by_ref_type: attendees_by_ref_type)
  end


  def delete(conn, %{"event_slug" => event_slug}) do

    event = conn.assigns.event

    changeset = Ecto.Changeset.change(event, %{
          slug: "DELETED_#{ event.slug }", # use a useless slug, so the original slug can be reused
          deleted_at: Macs.Util.naive_now()})
    Macs.Repo.update(changeset)

    conn
    |> put_flash(:info, "Deleted event")
    |> redirect(to: "/")
  end

  def tags_autocomplete(conn, %{"q" => tags_q}) do
    tags_q = String.replace(tags_q, ~r/[^a-zA-Z0-9]/, "")

    tags_q_ilike = "%#{ tags_q }%"

    items = Macs.Repo.all(Macs.Taggable.Tag |> where([t], ilike(t.name, ^tags_q_ilike )) |> limit(10))
    |> Enum.map(fn tag ->
      %{"name" => tag.name, "value" => tag.name}
    end)

    conn
    |> json(%{items: items})
  end

end
