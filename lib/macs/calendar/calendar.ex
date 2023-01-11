defmodule Macs.Calendar.Calendar do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Accounts.User
 
  schema "calendars" do

    belongs_to :created_by_user, User

    timestamps()
  end

  @doc false
  def changeset(calendar, attrs) do
    calendar
    |> cast(attrs, [:created_by_user_id])
    |> validate_required([:created_by_user_id])
  end

end
