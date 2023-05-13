defmodule Macs.Uploads do
  import Ecto.Query, warn: false
  alias Macs.Repo

  alias Macs.Uploads.Upload
  alias Macs.Accounts.User

  def image_entries_for_user(username) do
    image_urls = Upload
    |> join(:inner, [u], up in assoc(u, :user))
    |> where([up, u], u.username == ^username)
    |> select([up, u], %{id: up.id, url: up.url})
    |> Repo.all()

    image_urls
  end


  def create_image_url(attrs \\ %{}) do
    %Upload{}
    |> Upload.new_upload_changeset(attrs)
    |> Repo.insert()
  end

  def delete_upload_by_id(id) do
    %Upload{id: id}
    |> Repo.delete
  end
  
end
