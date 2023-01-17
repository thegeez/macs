defmodule MacsWeb.PageController do
  use MacsWeb, :controller

  alias Macs.Calendar

  def index(conn, params) do
    current_start_date_str = Map.get(params, "csd", nil)

    events = Calendar.events_for_frontpage(current_start_date_str)

    event_links = Calendar.event_links(events)
    
    calendar = Calendar.calendar_data(event_links, current_start_date_str)

    render(conn, "index.html",
      conn: conn,
      calendar: calendar,
      events: events)
  end
end
