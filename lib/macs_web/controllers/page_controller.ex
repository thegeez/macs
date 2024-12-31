defmodule MacsWeb.PageController do
  use MacsWeb, :controller

  alias Macs.Calendar

  def index(conn, params) do
    current_start_date_str = Map.get(params, "csd", nil)

    maybe_user = conn.assigns.current_user

    {tags_filter, tags_filter_op} = Calendar.tags_filter_and_op(params)

    {events, tags_freq} = Calendar.events_for_frontpage(current_start_date_str, maybe_user, tags_filter, tags_filter_op)

    event_links = Calendar.event_links(events)

    calendar = Calendar.calendar_data(event_links, current_start_date_str)

    render(conn, "index.html",
      conn: conn,
      calendar: calendar,
      events: events,
      tags: tags_freq,
      tags_filter: tags_filter,
      tags_filter_op: tags_filter_op
    )
  end

  def index_wall(conn, params) do
    current_start_date_str = Map.get(params, "csd", nil)

    maybe_user = conn.assigns.current_user

    {tags_filter, tags_filter_op} = Calendar.tags_filter_and_op(params)

    {events, tags_freq} = Calendar.events_for_frontpage(current_start_date_str, maybe_user, tags_filter, tags_filter_op)

    event_links = Calendar.event_links(events)

    calendar = Calendar.calendar_data(event_links, current_start_date_str)

    render(conn, "index_wall.html",
      conn: conn,
      calendar: calendar,
      events: events,
      tags: tags_freq,
      tags_filter: tags_filter,
      tags_filter_op: tags_filter_op
    )
  end


  def collect(conn, params) do
    conn
    |> put_layout(false)
    |> put_root_layout(false)
    |> render("collect.html")
    
  end

  
end
