defmodule Macs.Postings.PostTree do
  use Ecto.Schema
  # import Ecto.Changeset

  alias Macs.Forum.Topic
  alias Macs.Postings.Post

  alias Macs.Calendar.Calendar
  alias Macs.Calendar.Event
  alias Macs.Calendar.CalendarEvent

  schema "post_trees" do
    field :root_post_count, :integer

    belongs_to :topic, Topic
    belongs_to :calendar, Calendar
    belongs_to :calendar_event, CalendarEvent
    belongs_to :event, Event

    has_many :posts, Post # could be done with :through post_trees

    timestamps()
  end

  def allowed_to_post_for_post_tree(%Macs.Postings.PostTree{} = post_tree, user) do
    if post_tree == nil || user == nil do
      false
    else
      post_tree = post_tree
      |> Macs.Repo.preload([:topic, :event, :calendar_event])
      cond do
        topic = post_tree.topic ->
          Macs.Forum.Topic.allowed_to_post_reply(topic, user)
        event = post_tree.event ->
          Macs.Calendar.Event.allowed_to_post_reply(event, user)
        calendar_event = post_tree.calendar_event ->
          Macs.Calendar.CalendarEvent.allowed_to_post_reply(calendar_event, user)
        true -> false
      end
    end
  end

  def allowed_to_post_reply_for_post(%Macs.Postings.Post{} = post, user) do
    if post == nil || user == nil do
      false
    else
      post_tree = Ecto.assoc_loaded?(post.post_tree) && post.post_tree
      allowed_to_post_for_post_tree(post_tree, user)
    end
  end

end
