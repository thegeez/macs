defmodule Macs.Forum.TopicCategory do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Accounts.User
  alias Macs.Forum.Topic

  schema "topic_categories" do
    field :description, :string
    field :position, :integer
    field :slug, :string
    field :title, :string
    field :topic_count, :integer, default: 0
    field :view_count, :integer, default: 0
    #field :created_by_user_id, :id
    #field :last_topic, :id

    belongs_to :created_by_user, User # TODO is null for those from seeds!
    has_many :topics, Topic
    belongs_to :last_topic, Topic

    timestamps()
  end

  @doc false
  def changeset(topic_category, attrs) do
    topic_category
    |> cast(attrs, [:title, :description, :view_count, :topic_count, :position])
    |> validate_required([:title, :description, :position])
    |> Macs.Util.put_slug(:slug, :title)
    |> validate_required([:slug])
    |> unique_constraint(:slug)
  end

  def allowed_to_create_topic(_topic_category, user) do
    if user do
      true
    else
      false
    end
  end
end
