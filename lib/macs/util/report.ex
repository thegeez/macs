defmodule Macs.Util.Report do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Accounts.User
  alias Macs.Forum.Topic
  alias Macs.Forum.Post

  schema "reports" do
    belongs_to :reporting_user, User
    belongs_to :topic, Topic
    belongs_to :post, Post
    belongs_to :user, User

    belongs_to :handled_user, User

    timestamps()
  end

  # changeset ensure one-of post_id/topic_id set
  def changeset(report, attrs) do
    report
    |> cast(attrs, [:reporting_user_id, :post_id, :topic_id, :user_id])
    |> validate_required([:reporting_user_id])
    |> validate_exactly_one_of([:post_id, :topic_id, :user_id])
  end

  def validate_exactly_one_of(changeset, fields) do
    set_fields = Enum.filter(fields, fn field -> get_field(changeset, field, nil) end)
    if length(set_fields) == 1 do
      changeset
    else
      error_fields = if length(set_fields) == 0 do fields else set_fields end
      Enum.reduce(error_fields, changeset, fn field, acc ->
        add_error(acc, field, "Need to have 1 and only 1 polymorphic belongs to")
      end)
    end
  end
end
