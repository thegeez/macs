defmodule MacsWeb.EventController do
  use MacsWeb, :controller

  alias Macs.Calendar
  alias Macs.Calendar.Event


  plug :allowed_to_create_event when action in [:new_event, :create_event]

  plug :allowed_to_edit_event when action in [:edit,
                                              :update
                                              #, :delete
                                             ]

  def show(conn, %{"event_slug" => event_slug}) do
    event = Macs.Repo.get_by!(Event, slug: event_slug)
    text(conn, "Event #{inspect(event)}")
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



  
end
