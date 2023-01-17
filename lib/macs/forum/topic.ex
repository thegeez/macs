defmodule Macs.Forum.Topic do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Forum.TopicCategory
  alias Macs.Postings.Post
  alias Macs.Postings.PostTree
  alias Macs.Accounts.User
  
  schema "topics" do
    field :locked, :boolean, default: false
    field :post_count, :integer
    field :slug, :string
    field :sticky, :boolean, default: false
    field :hidden, :boolean, default: false
    field :title, :string
    field :view_count, :integer

    belongs_to :topic_category, TopicCategory

    belongs_to :created_by_user, User
    # has_many :posts, Post # could be done with :through post_trees
    belongs_to :last_post, Post

    has_one :post_tree, PostTree

    timestamps()
  end

  @doc false
  def changeset(topic, attrs) do
    topic
    |> cast(attrs, [:title, :locked, :sticky, :view_count, :post_count])
    |> validate_required([:title, :locked, :sticky, :view_count, :post_count])
    |> Macs.Util.put_slug(:slug, :title)
    |> validate_required([:slug])
    |> unique_constraint(:slug)
    |> cast_assoc(:created_by_user, required: true)
  end

  def create_topic_changeset(topic, attrs) do

    topic_cs = topic
    |> cast(attrs, [:title, :topic_category_id])
    |> validate_required([:title, :topic_category_id])
    |> validate_length(:title, min: 10, max: 160)
    |> Macs.Util.put_slug(:slug, :title)
    |> validate_required([:slug])
    |> unique_constraint(:slug)
    |> put_assoc(:created_by_user, attrs["created_by_user"] || raise "missing created_by_user for create_topic")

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

  def allowed_to_view(_topic, _user) do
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
