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

  def md_postprocessor({"a", attrs, contents, _meta}) do
    {"a", attrs ++ [{"rel","nofollow"}], contents, %{}}
  end
  def md_postprocessor({"img", attrs, _contents, meta}) do
    url = Enum.find_value(attrs,
      fn {"src", src} -> src
         _attr -> nil end)
    img_elem = {"img", attrs ++ [{"class", "md_image"}], nil, meta}

    if url do
      {:replace, {"a", [{"href", url}, {"rel","nofollow"}, {"target", "_blank"}], [img_elem], %{}}}
    else
      img_elem
    end
  end
  require Integer
  def md_postprocessor(text) when is_binary(text) do
    at_parts = Regex.split(~r/@(\w+)/, text, include_captures: true)

    new_node = for {piece, i} <- Enum.with_index(at_parts), into: [] do
      if Integer.is_odd(i) do
        username = String.trim(piece, "@")
        {"a", [{"href", "/profile/" <> username}], [username], %{}}
      else
        [piece]
      end
    end
    {"span", [], new_node, %{}}
  end
  def md_postprocessor(node) do
    node
  end


  def render_text_to_markdown(nil) do
    nil
  end
  def render_text_to_markdown(post) do
    earmark_options =  %Earmark.Options{smartypants: false, # do not user curly quotes
                                        postprocessor: &md_postprocessor/1
                                       }

    post_markdown = case Earmark.as_html(post.text, earmark_options) do
                      {:ok, post_md, _msgs} -> post_md
                      _ -> post.text
                    end
    Map.put(post, :markdown, post_markdown)
  end

end
