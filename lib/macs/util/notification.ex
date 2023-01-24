defmodule Macs.Util.Notification do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Accounts.User
  alias Macs.Forum.Topic
  alias Macs.Postings.Post
  alias Macs.Calendar.Event

  # todo add the topic notifications
  @notification_types ["POST_MENTION", "EVENT_MENTION"]

  schema "notifications" do
    belongs_to :user, User
    belongs_to :topic, Topic
    belongs_to :post, Post
    belongs_to :event, Event

    field :notification_type, :string

    field :read_at, :naive_datetime

    timestamps()
  end

  # changeset ensure one-of post_id/topic_id set
  def changeset(report, attrs) do
    report
    |> cast(attrs, [:user_id, :post_id, :topic_id, :event_id, :notification_type])
    |> validate_required([:user_id])
    |> validate_inclusion(:notification_type, @notification_types)
    |> Macs.Util.validate_exactly_one_of([:post_id, :topic_id, :event_id])
    |> unique_constraint(:notification_unique, name: :notification_unique)
  end

end
