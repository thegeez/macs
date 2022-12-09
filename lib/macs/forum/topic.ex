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
    post = Post.topic_first_post_changeset(%Post{}, %{"text" => attrs["post"], "user" => attrs["created_by_user"]})
    
    topic
    |> cast(attrs, [:title, :topic_category_id])
    |> validate_required([:title, :topic_category_id])
    |> Macs.Util.put_slug(:slug, :title)
    |> validate_required([:slug])
    |> unique_constraint(:slug)
    |> put_assoc(:posts, [post])
    |> put_assoc(:created_by_user, attrs["created_by_user"] || raise "missing created_by_user for create_topic")
  end


end
