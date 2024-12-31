defmodule MacsWeb.CollectController do
  use MacsWeb, :controller

  def index(conn, params) do
    conn
    |> put_layout(false)
    |> put_root_layout(false)
    |> render("index.html")
    
  end

  
end
