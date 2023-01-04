defmodule Macs.Forum.Post do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Accounts.User
  alias Macs.Forum.Topic
  alias Macs.Forum.PostEdit

  schema "posts" do
    field :text, :string
    #field :user_id, :id
    #field :topic_id, :id

    field :edits_count, :integer
    field :deleted_at, :naive_datetime

    belongs_to :user, User
    belongs_to :topic, Topic
    belongs_to :parent_post, Macs.Forum.Post

    has_many :post_edit, PostEdit
    
    timestamps()
  end

  @doc false
  def topic_first_post_changeset(post, attrs) do
    # not checking topic_id required as this is used when creating topic and first post at the same time, with ecto setting the topic_id
    post
    |> cast(attrs, [:text])
    |> validate_required([:text])
    |> validate_text()
    |> put_assoc(:user, attrs["user"] || raise "missing user for post")
   
  end

  def topic_root_post_changeset(post,attrs) do
    # any root post without an parent_post_id, but will have topic_id set because it is not the first post
    post
    |> cast(attrs, [:text, :topic_id])
    |> validate_required([:text])
    |> validate_text()
    |> put_assoc(:user, attrs["user"] || raise "missing user for post")
   
  end

  
  def changeset(post, attrs) do
    post
    |> cast(attrs, [:text, :topic_id, :parent_post_id])
    |> validate_required([:text, :topic_id])
    |> validate_text()
    |> put_assoc(:user, attrs["user"] || attrs[:user] || raise "missing user for post")
  end

  defp validate_text(changeset) do
    changeset
    |> validate_length(:text, min: 2, max: 10000)
  end

  def allowed_to_edit_post(post, user, user_is_moderator) do
    cond do
      user == nil -> false
      post == nil -> false
      post.deleted_at -> false
      user.is_master -> true
      post.user_id == user.id -> true
      user_is_moderator -> true
      true -> false
    end
  end

  def edit_changeset(post, attrs) do
    post
    |> cast(attrs, [:text, :topic_id])
    |> validate_required([:text, :topic_id])
    |> validate_text()
  end

end
