defmodule Macs.Uploads.Upload do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Accounts.User

  schema "uploads" do
    belongs_to :user, User
    field :url, :string

    timestamps()
  end

  def new_upload_changeset(upload, attrs) do
    upload
    |> cast(attrs, [:url])
    |> validate_required([:url])
    |> put_assoc(:user, attrs["user"] || attrs[:user] || raise "missing user for upload")
  end

end
