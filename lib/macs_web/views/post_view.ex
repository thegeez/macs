defmodule MacsWeb.PostView do
  use MacsWeb, :view

  require Ecto.Query

  def load_post_edits(post) do
    user_q = Ecto.Query.select(Macs.Accounts.User, [:username])
    post = Macs.Repo.preload(post, [post_edit: [user: user_q]])
    Enum.reverse(post.post_edit)
    |> Enum.map(fn post_edit ->
      %{markdown: markdown_before} = Macs.Postings.Post.render_text_to_markdown(%{text: post_edit.text_before})
      Map.put(post_edit, :markdown_before, markdown_before)
    end)
  end
end
