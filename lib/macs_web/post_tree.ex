defmodule MacsWeb.PostTree do
  use MacsWeb, :controller

  alias Macs.Forum
  alias Macs.Forum.Topic
  alias Macs.Forum.Post

  def create_root_post(conn, params, post_tree) do

    post_tree_id = post_tree.id

    new_root_post_params = %{"text" => params["post"]["text"],
                             "post_tree_id" => post_tree_id,
                             "user" => conn.assigns.current_user}

    case Forum.create_root_post(new_root_post_params) do
      {:ok, post} ->
        {page_n, per_page_n} = Forum.last_page_for_post_tree_after_new_root_post(post_tree)

        {:ok, post, %{page_n: page_n, per_page_n: per_page_n}}

      {:error, root_post_changeset} ->
        root_posts = Forum.root_posts_for_post_tree(post_tree_id, params)

        {:error, root_post_changeset, root_posts}
    end
  end

  
end
