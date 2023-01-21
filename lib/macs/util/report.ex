defmodule Macs.Util.Report do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Accounts.User
  alias Macs.Forum.Topic
  alias Macs.Postings.Post
  alias Macs.Calendar.Event

  schema "reports" do
    belongs_to :reporting_user, User
    belongs_to :topic, Topic
    belongs_to :post, Post
    belongs_to :user, User
    belongs_to :event, Event

    belongs_to :handled_user, User

    timestamps()
  end

  # changeset ensure one-of post_id/topic_id set
  def changeset(report, attrs) do
    report
    |> cast(attrs, [:reporting_user_id, :post_id, :topic_id, :user_id, :event_id])
    |> validate_required([:reporting_user_id])
    |> Macs.Util.validate_exactly_one_of([:post_id, :topic_id, :user_id, :event_id])
    |> unique_constraint(:report_unique, name: :report_unique)
  end

end
