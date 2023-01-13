defmodule Macs.Forum.PostTree do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Forum.{Topic, TopicCategory, Post}
  alias Macs.Accounts.User

  alias Macs.Calendar.{Calendar, Event, CalendarEvent}
  
  schema "post_trees" do
    field :root_post_count, :integer

    belongs_to :topic, Topic
    belongs_to :calendar, Calendar
    belongs_to :calendar_event, CalendarEvent
    belongs_to :event, Event

    has_many :posts, Post # could be done with :through post_trees

    timestamps()
  end

  def allowed_to_post_reply(post_tree, user) do
    if post_tree == nil || user == nil do
      false
    else
      cond do
        topic = Ecto.assoc_loaded?(post_tree.topic) && post_tree.topic ->
          Macs.Forum.Topic.allowed_to_post_reply(topic, user)
        true -> false
      end
    end
  end

end
