defmodule MacsWeb.ProfileController do
  use MacsWeb, :controller

  def show(conn, %{"username" => username}) do
    # render(conn, "index.html")
    text(conn, "Profile for #{username}")
  end
end
