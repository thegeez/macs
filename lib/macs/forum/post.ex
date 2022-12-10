defmodule Macs.Forum.Post do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Accounts.User
  alias Macs.Forum.Topic
  
  schema "posts" do
    field :text, :string
    #field :user_id, :id
    #field :topic_id, :id

    belongs_to :user, User
    belongs_to :topic, Topic
    
    timestamps()
  end

  @doc false
  def topic_first_post_changeset(post, attrs) do
    # not checking topic_id required as this is used when creating topic and first post at the same time, with ecto setting the topic_id
    post
    |> cast(attrs, [:text])
    |> validate_required([:text])
    |> validate_length(:text, min: 2)
    |> put_assoc(:user, attrs["user"] || raise "missing user for post")
   
  end

    def changeset(post, attrs) do
    post
    |> cast(attrs, [:text, :topic_id])
    |> validate_required([:text, :topic_id])
    |> validate_length(:text, min: 2)
    |> put_assoc(:user, attrs["user"] || raise "missing user for post")
   
  end
end
