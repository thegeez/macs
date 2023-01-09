defmodule MacsWeb.PageController do
  use MacsWeb, :controller

  alias Macs.Calendar

  def index(conn, params) do
    current_start_date_str = Map.get(params, "csd", nil)

    event_links = %{"01-09" => "ELINK_WOTO",
                    "01-26" => "Erot1",
                    "01-27" => "Erot2"}
    
    calendar = Calendar.calendar_data(event_links, current_start_date_str)
    render(conn, "index.html", conn: conn, calendar: calendar)
  end
end
