defmodule Macs.Forum.Topic do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Forum.{TopicCategory, Post}
  alias Macs.Accounts.User
  
  schema "topics" do
    field :description, :string # TODO remove from topics
    field :locked, :boolean, default: false
    field :post_count, :integer
    field :root_post_count, :integer
    field :slug, :string
    field :sticky, :boolean, default: false
    field :hidden, :boolean, default: false
    field :title, :string
    field :view_count, :integer
    #field :topic_category, :id
    #field :created_by_user_id, :id
    #field :last_post, :id

    belongs_to :topic_category, TopicCategory
    belongs_to :created_by_user, User
    has_many :posts, Post
    belongs_to :last_post, Post

    timestamps()
  end

  @doc false
  def changeset(topic, attrs) do
    topic
    |> cast(attrs, [:title, :locked, :sticky, :view_count, :post_count, :root_post_count])
    |> validate_required([:title, :locked, :sticky, :view_count, :post_count, :root_post_count])
    |> Macs.Util.put_slug(:slug, :title)
    |> validate_required([:slug])
    |> unique_constraint(:slug)
    |> cast_assoc(:created_by_user, required: true)
  end

  def create_topic_changeset(topic, attrs) do

    # TODO can this be done with a nested 'form' so there's no need to rename the post fields? Nor manually move over the errors from the post changeset to the topic changeset?

    post = Post.topic_first_post_changeset(%Post{}, %{"text" => attrs["post"], "user" => attrs["created_by_user"]})

    topic_cs = topic
    |> cast(attrs, [:title, :topic_category_id])
    |> validate_required([:title, :topic_category_id])
    |> validate_length(:title, min: 10, max: 160)
    |> Macs.Util.put_slug(:slug, :title)
    |> validate_required([:slug])
    |> unique_constraint(:slug)
    |> put_assoc(:posts, [post]) # Warning! only works when creating a new topic + first post, would replace all existing posts with only the new one!
    |> put_assoc(:created_by_user, attrs["created_by_user"] || raise "missing created_by_user for create_topic")

    text_error_in_post = !post.valid? && post.errors[:text]
    topic_cs = if text_error_in_post do
      add_error(topic_cs, :post, elem(text_error_in_post,0), elem(text_error_in_post, 1))
    else
      topic_cs
    end

    topic_cs
  end


  def allowed_to_post_reply(topic, user) do
    cond do
      user == nil -> false
      topic == nil -> false
      #topic.hidden -> false
      topic.locked -> false
      #topic.deleted -> false
      allowed_to_view(topic, user) -> true
    end
  end

  def allowed_to_view(topic, user) do
    true
  end

  def allowed_to_edit_topic(topic, user, user_is_moderator) do
    cond do
      user == nil -> false
      topic == nil -> false
      user.is_master -> true
      topic.locked -> false
      topic.created_by_user_id == user.id -> true
      user_is_moderator -> true
      true -> false
    end
  end

  def edit_props_changeset(topic, attrs) do
    # only change title allowed, slug will remain static
    topic
    |> cast(attrs, [:title, :hidden, :locked])
    |> validate_required([:title])
  end

  
end
