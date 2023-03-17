defmodule MacsWeb.UploadController do
  use MacsWeb, :controller

  alias Macs.Repo

  alias Macs.Dospaces.Upload

  import Ecto.Query

  plug :restrict_dev_access when action in [:index]

  @allowed_usernames %{"forumadmin" => true,
                       "admin" => true,
                       "calendar" => true,
                       "gijs" => true}

  defp restrict_dev_access(conn, _opts) do
    with %{username: username} <- conn.assigns.current_user,
         true <- Map.get(@allowed_usernames, username)
      do
      conn
      else
        _ ->
          conn
          |> text("not allowed")
          |> halt()
    end
  end

  def index(conn, _params) do

    bucket = conn.query_params["bucket"]
    key = conn.query_params["key"]
    picture_url = if bucket && key do
      Upload.picture_url(bucket, key)
    else
      nil
    end

    {"host", host} = List.keyfind(conn.req_headers, "host",0)

    our_link = if String.starts_with?(host, "localhost") do
      "http://#{ host }"
    else
      "https://#{ host }"
    end

    # todo redirect to somewhere to log the upload in the db
    our_path = conn.request_path

    s3_upload_config = Upload.s3_upload_request(our_link, our_path)

    conn
    |> render("index.html",
    conn: conn,
    picture_url: picture_url,
    s3_upload_config: s3_upload_config
    )
  end
end

