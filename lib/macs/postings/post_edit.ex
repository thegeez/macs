defmodule Macs.Postings.PostEdit do
  use Ecto.Schema
  # import Ecto.Changeset

  alias Macs.Accounts.User
  alias Macs.Postings.Post
  
  schema "post_edits" do
    field :text_before, :string
    #field :user_id, :id
    #field :topic_id, :id

    belongs_to :user, User
    belongs_to :post, Post

    timestamps()
  end

end
