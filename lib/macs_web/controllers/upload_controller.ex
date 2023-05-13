defmodule MacsWeb.UploadController do
  use MacsWeb, :controller

  alias Macs.Repo

  alias Macs.Accounts

  alias Macs.Dospaces.Upload
  alias Macs.Uploads

  import Ecto.Query

  plug :restrict_dev_access when action in [:index, :center, :delete]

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

    our_link = get_our_link(conn)
    
    # todo redirect to somewhere to log the upload in the db
    our_path = "/upload/#{ conn.assigns.current_user.username }/upload_success" #conn.request_path

    s3_upload_config = Upload.s3_upload_request(our_link, our_path)

    conn
    |> render("index.html",
    conn: conn,
    picture_url: picture_url,
    s3_upload_config: s3_upload_config
    )
  end

  def center_reload(conn, params) do
    conn
    |> put_layout(false)
    |> put_root_layout(false)
    |> center_content(params)
  
  end
  
  
  def center_content(conn, _params) do
    username = conn.assigns.current_user.username

    image_entries = Uploads.image_entries_for_user(username);

    our_link = get_our_link(conn)
    our_path = "/upload/#{ username }/upload_success" #conn.request_path

    s3_upload_config = Upload.s3_upload_request(our_link, our_path)


    conn
    |> render("center.html",
    conn: conn,
    image_entries: image_entries,
    s3_upload_config: s3_upload_config
    )
  end

  
  def center(conn, params) do
    conn
    |> put_layout("modal.html")
    |> put_resp_header("HX-Trigger-After-Swap", "htmx:modalsAdded")
    |> put_root_layout(false)
    |> center_content(params)
  end

  def upload_success(conn, %{"username" => username} = params) do
    bucket = conn.query_params["bucket"]
    key = conn.query_params["key"]

    url = Upload.picture_url(bucket, key)

    user = %{id: user_id} = Accounts.get_user_by_username(username)

    image_attrs = %{url: url,
                    user: user}

    #todo case ok ok or error!!!
    res = Uploads.create_image_url(image_attrs)
    IO.puts("upload success res: ")
    IO.inspect(res)
    

    
    # conn
    # |> put_resp_header("access-control-allow-origin", "*")
    # # |> put_resp_header("HX-Reswap", "none") # keep original upload form
    # #|> html("<div id=\"images_list\" hx-swap-oob=\"beforeend\"><div>you uploaded! #{ bucket } and #{ key } and you are: #{ username }</div></div><div>FORM REPLACED</div>")
    # # todo put single image box in a template snippet to use same as in center.html.heex
    # |> html("<div id=\"images_list\" hx-swap-oob=\"beforeend\">
    # <div class=\"uploaded_image\"><p>NEW image <img src=\"#{ url }\"/></p></div>
    # </div><div></div>")


    # conn
    # |> put_layout(false)
    # |> put_root_layout(false)
    # |> put_resp_header("access-control-allow-origin", "*")
    # |> center_content(params)

    conn
    |> put_layout(false)
    |> put_root_layout(false)
    |> put_resp_header("access-control-allow-origin", "*")
    |> put_resp_header("HX-Reswap", "innerHTML")
    |> put_resp_header("HX-Retarget", "#modal_content")
    |> text("")
  end


  def upload_success_cors_options(conn, params) do
    # this is called when the request to spaces succeeded so the XMLHttpRequest in the client wants to GET the success_action_url

    origins_and_hosts = [] ++ get_req_header(conn, "origin") ++ get_req_header(conn, "host")
    referer = get_req_header(conn, "referer")
    IO.puts("origins_and_hosts")
    IO.inspect(origins_and_hosts)
    IO.inspect(referer)

    is_allowed = Enum.any?(origins_and_hosts, fn origin ->
      String.starts_with?(origin, "localhost") || String.starts_with?(origin, "spotlightboard.com")
    end) or
    String.starts_with?(referer, "http://localhost") or
    String.starts_with?(referer, "https://spotlightboard.com")

    if not is_allowed do
      conn
      |> put_status(403)
      |> text("")
    else

      allowed_origin_value = "*"

      conn
      |> put_resp_header("access-control-allow-headers", "*")
      |> put_resp_header("access-control-allow-methods", "GET")
      |> put_resp_header("access-control-allow-origin", allowed_origin_value)
      |> put_resp_header("access-control-max-age", "6000")
      |> text("")
    end
  end


  defp get_our_link(conn) do
    {"host", host} = List.keyfind(conn.req_headers, "host",0)

    our_link = if String.starts_with?(host, "localhost") do
      "http://#{ host }"
    else
      "https://#{ host }"
    end

    our_link
  end


  def delete(conn, params) do

    %{"image_id" => image_id} = params

    # if delete fails ignore it
    res = Uploads.delete_upload_by_id(String.to_integer(image_id))

    params = Map.put(params, "username", conn.assigns.current_user.username)
    
    # conn
    # |> put_layout(false)
    # |> put_root_layout(false)
    # |> put_resp_header("HX-Retarget", "#modal_content")
    # |> put_resp_header("HX-Reswap", "innerHTML")
    # |> center_content(params)


    conn
    |> put_layout(false)
    |> put_root_layout(false)
    |> put_resp_header("HX-Reswap", "none")
    |> put_resp_header("HX-Trigger-After-Swap", "htmx:reload_upload_center")
    |> text("")
  end

end

