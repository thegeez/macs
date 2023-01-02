defmodule MacsWeb.PostView do
  use MacsWeb, :view

  require Ecto.Query
  def load_post_edits(post) do
    user_q = Ecto.Query.select(Macs.Accounts.User, [:username])
    post = Macs.Repo.preload(post, [post_edit: [user: user_q]])
    Enum.reverse(post.post_edit)
  end
end
