defmodule Macs.Postings.Post do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Accounts.User
  alias Macs.Postings.PostTree
  alias Macs.Postings.PostEdit

  schema "posts" do
    field :text, :string
    #field :user_id, :id


    field :edits_count, :integer
    field :deleted_at, :naive_datetime

    belongs_to :user, User
    belongs_to :post_tree, PostTree
    belongs_to :parent_post, Macs.Postings.Post

    has_many :post_edit, PostEdit

    # has_one :topic, through: [:post_tree, :topic]

    timestamps()
  end

  @doc false
  def topic_first_post_changeset(post, attrs) do
    # not checking post_tree_id required as this is used when creating topic and first post at the same time, setting the post_tree_id in the transaction
    post
    |> cast(attrs, [:text])
    |> validate_required([:text])
    |> validate_text()
    |> put_assoc(:user, attrs["user"] || raise "missing user for post")
   
  end

  def post_tree_root_post_changeset(post,attrs) do
    # any root post without an parent_post_id, but will have post_tree_id set because it is not the first post

    post
    |> cast(attrs, [:text, :post_tree_id])
    |> validate_required([:text, :post_tree_id])
    |> validate_text()
    |> put_assoc(:user, attrs["user"] || raise "missing user for post")
   
  end

  
  def changeset(post, attrs) do
    post
    |> cast(attrs, [:text, :post_tree_id, :parent_post_id])
    |> validate_required([:text, :post_tree_id])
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
    |> cast(attrs, [:text, :post_tree_id])
    |> validate_required([:text, :post_tree_id])
    |> validate_text()
  end




  def render_text_to_markdown(nil) do
    nil
  end
  def render_text_to_markdown(post) do
    post_markdown = Macs.Util.to_markdown(post.text)

    Map.put(post, :markdown, post_markdown)
  end

end
