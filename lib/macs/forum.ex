defmodule Macs.Forum do
  @moduledoc """
  The Forum context.
  """

  import Ecto.Query, warn: false
  alias Macs.Repo

  alias Macs.Forum.{Topic, TopicCategory, Post, PostEdit}
  alias Macs.Accounts.User

  def list_topics_for_category_paginate(category_id, params) do
    # Repo.all(from t in Topic, where: t.topic_category_id == ^category_id, order_by: [desc: :sticky, desc: :inserted_at], preload: [created_by_user: ^(from u in User, select: [:username])])
    query = from t in Topic, where: t.topic_category_id == ^category_id, where: not t.hidden,  order_by: [desc: :sticky, desc: :inserted_at], preload: [created_by_user: ^(from u in User, select: [:username]), last_post: ^(from p in Post, select: [:inserted_at, :user_id], preload: [user: ^(from u in User, select: [:username])])]
    opts = [total_count: Map.get(params, "total_count", nil)]
    params = Map.take(params, ["per_page", "page"])
    Repo.paginate(query, params, opts)
  end
  
  # def list_topics_for_category(category_id) do
  #   # Repo.all(from t in Topic, where: t.topic_category_id == ^category_id, order_by: [desc: :sticky, desc: :inserted_at], preload: [created_by_user: ^(from u in User, select: [:username])])
  #   query = from t in Topic, where: t.topic_category_id == ^category_id, where: t.hidden == false, order_by: [desc: :sticky, desc: :inserted_at], preload: [created_by_user: ^(from u in User, select: [:username])]
  #   Repo.all(query)
  # end

  # topic = Macs.Repo.get(Macs.Forum.Topic, 6)
  # cs = Ecto.Changeset.change(topic, %{sticky: true})
  # Macs.Repo.update()
  
  @doc """
  Returns the list of topics.

  ## Examples

      iex> list_topics()
      [%Topic{}, ...]

  """
  def list_topics do
    Repo.all(Topic)
  end

  @doc """
  Gets a single topic.

  Raises `Ecto.NoResultsError` if the Topic does not exist.

  ## Examples

      iex> get_topic!(123)
      %Topic{}

      iex> get_topic!(456)
      ** (Ecto.NoResultsError)

  """
  def get_topic!(id) do
    Repo.get!(Topic, id)
  end
  
  def get_topic_for_show!(id) do
    topic = Repo.get!((from t in Topic,
      preload: [topic_category: ^(from tc in TopicCategory, select: [:id, :title, :slug]),
                created_by_user: ^(from u in User, select: [:id, :username])]
    ), id)
    topic_inc_view_count(topic.id)
    topic
  end


  # fragment complains when using string variables due to injection risk, module field works
  @posts_tree_q """
                (
                  WITH RECURSIVE posts_tree AS (
                  (SELECT
                    p.id,
                    p.text,
                    p.topic_id,
                    p.parent_post_id,
                    p.user_id,
                    p.edits_count,
                    p.deleted_at,
                    p.inserted_at
                   FROM posts p
                   where p.topic_id = _TOPIC_ID_ AND p.parent_post_id IS NULL ORDER BY p.id ASC _OFFSET_ LIMIT _LIMIT_
                  )
                  UNION ALL
                 SELECT
                  child.id,
                  child.text,
                  child.topic_id,
                  child.parent_post_id,
                  child.user_id,
                  child.edits_count,
                  child.deleted_at,
                  child.inserted_at
                FROM
                posts AS child
                JOIN posts_tree AS parent ON child.parent_post_id = parent.id
               )
               SELECT * FROM posts_tree AS pt ORDER BY pt.id
              )
              """

  @topic_posts_per_page 10
  def topic_posts_per_page do
    @topic_posts_per_page
  end

  defp posts_tree_q(topic_id_int, page_n, per_page_n) do
    topic_id_int = abs(topic_id_int) # TODO proper check that topic_id is an integer
    topic_id_str = "#{topic_id_int}"


    require Logger
    Logger.warn("What is page_n #{inspect(page_n)}")
    offset_n = if page_n do
      ((page_n && abs(page_n)) - 1) * per_page_n # TODO proper check that offset_n is an integer
    else
      0
    end
    
    offset = case offset_n do
      0 -> ""
      n when is_number(n) -> " OFFSET #{offset_n} "
      true -> ""
    end

    # TODO use $1 $2 etc for this
    @posts_tree_q
    |> String.replace("_TOPIC_ID_", topic_id_str)
    |> String.replace("_LIMIT_", "#{ per_page_n }")
    |> String.replace("_OFFSET_", offset)
  end

  def post_trees_for_topic(topic_id, page_n, per_page_n) do
    topic_id_int = String.to_integer(topic_id)

    {:ok, raw_q_res} = Ecto.Adapters.SQL.query(Macs.Repo, posts_tree_q(topic_id_int, page_n, per_page_n))

    rows = raw_q_res.rows
    columns = raw_q_res.columns

    models = Enum.map(rows, fn row ->
      Repo.load(Post, {columns, row})
      |> Post.render_text_to_markdown
    end)

    models = Repo.preload(models, [:user])

    models
  end


  def last_page_for_topic_after_new_root_post(topic) do
    root_post_count = topic.root_post_count + 1 # assume topic has not been updated
    per_page_n = @topic_posts_per_page
    {max(1, div(root_post_count - 1, per_page_n) + 1), per_page_n}
  end
  

  @post_row_number_q """
  WITH numbered_table AS (
  SELECT p.id,
  ROW_NUMBER() over(ORDER BY id ASC) as row_n

  FROM posts p WHERE p.topic_id = $2 AND p.parent_post_id IS NULL
  )
  SELECT id, row_n from numbered_table WHERE id =
  (WITH RECURSIVE PostParent AS
(
    SELECT p.id, p.parent_post_id
        FROM posts p WHERE p.id = $1
    UNION ALL
    SELECT p.id, p.parent_post_id
        FROM posts p JOIN PostParent ON p.id = PostParent.parent_post_id
)
SELECT id FROM PostParent ORDER BY id ASC LIMIT 1)
  """
  def page_index_in_topic_for_post(topic_id, post_id, per_page) do
    # find root_parent of post_id
    # find rank in topic
    # div by per page

    topic_id_int = String.to_integer(topic_id)
    post_id_int = String.to_integer(post_id)
    
    {:ok, raw_q_res} = Ecto.Adapters.SQL.query(Macs.Repo, @post_row_number_q, [post_id_int, topic_id_int])

    %Postgrex.Result{num_rows: 1, rows: [[post_id_int, post_row_number]]} = raw_q_res

    # post row number starts at 1
    # page_n starts at 1
    page_n = floor((post_row_number - 1) / per_page) + 1
  end
  
  @doc """
  Creates a topic.

  ## Examples

      iex> create_topic(%{field: value})
      {:ok, %Topic{}}

      iex> create_topic(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_topic(attrs \\ %{}) do
    # require Logger
    # Logger.warn("Hello create_topic #{inspect(attrs)}")

    topic_op_res = %Topic{}
    |> Topic.create_topic_changeset(attrs)
    |> Repo.insert()

    case topic_op_res do
      {:ok, topic} ->
        category_refresh_stats(topic.topic_category_id)
        {:ok, topic}
      {:error, changeset} ->
        # move slug not unique error to title error "title too similar to an existing title"
        changeset = if changeset.errors[:slug] do
          Ecto.Changeset.add_error(changeset, :title, "title is too similar to an existing title")
        else
          changeset
        end
        {:error, changeset}
    end
  end
 
  @doc """
  Updates a topic.

  ## Examples

      iex> update_topic(topic, %{field: new_value})
      {:ok, %Topic{}}

      iex> update_topic(topic, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_topic(%Topic{} = topic, attrs) do
    topic
    |> Topic.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a topic.

  ## Examples

      iex> delete_topic(topic)
      {:ok, %Topic{}}

      iex> delete_topic(topic)
      {:error, %Ecto.Changeset{}}

  """
  def delete_topic(%Topic{} = topic) do
    Repo.delete(topic)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking topic changes.

  ## Examples

      iex> change_topic(topic)
      %Ecto.Changeset{data: %Topic{}}

  """
  def change_topic(%Topic{} = topic, attrs \\ %{}) do
    Topic.changeset(topic, attrs)
  end


  # for now only update of title allowed, might include locked etc later
  def change_topic_props(%Topic{} = topic, attrs \\ %{}) do
    Topic.edit_props_changeset(topic, attrs)
  end

  def update_topic_props(%Topic{} = topic, attrs) do
    # TODO also track edit history
    update_res = topic
    |> Topic.edit_props_changeset(attrs)
    |> Repo.update()


    if {:ok, topic} = update_res do
        category_refresh_stats(topic.topic_category_id)
    end

    update_res
  end

  alias Macs.Forum.TopicCategory

  @doc """
  Returns the list of topic_categories.

  ## Examples

      iex> list_topic_categories()
      [%TopicCategory{}, ...]

  """
  def list_topic_categories do
    # todo join instead of preload?
    Repo.all(from t in TopicCategory, order_by: [asc: :position], preload: [last_topic: ^(from t in Topic, select: [:id, :title, :slug])])
  end

  @doc """
  Gets a single topic_category.

  Raises `Ecto.NoResultsError` if the Topic category does not exist.

  ## Examples

      iex> get_topic_category!(123)
      %TopicCategory{}

      iex> get_topic_category!(456)
      ** (Ecto.NoResultsError)

  """
  def get_topic_category!(id) do
    Repo.get!(TopicCategory, id)
  end

  @doc """
  Creates a topic_category.

  ## Examples

      iex> create_topic_category(%{field: value})
      {:ok, %TopicCategory{}}

      iex> create_topic_category(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_topic_category(attrs \\ %{}) do
    %TopicCategory{}
    |> TopicCategory.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a topic_category.

  ## Examples

      iex> update_topic_category(topic_category, %{field: new_value})
      {:ok, %TopicCategory{}}

      iex> update_topic_category(topic_category, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_topic_category(%TopicCategory{} = topic_category, attrs) do
    topic_category
    |> TopicCategory.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a topic_category.

  ## Examples

      iex> delete_topic_category(topic_category)
      {:ok, %TopicCategory{}}

      iex> delete_topic_category(topic_category)
      {:error, %Ecto.Changeset{}}

  """
  def delete_topic_category(%TopicCategory{} = topic_category) do
    Repo.delete(topic_category)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking topic_category changes.

  ## Examples

      iex> change_topic_category(topic_category)
      %Ecto.Changeset{data: %TopicCategory{}}

  """
  def change_topic_category(%TopicCategory{} = topic_category, attrs \\ %{}) do
    TopicCategory.changeset(topic_category, attrs)
  end

  alias Macs.Forum.Post

  @doc """
  Returns the list of posts.

  ## Examples

      iex> list_posts()
      [%Post{}, ...]

  """
  def list_posts do
    Repo.all(Post)
  end

  @doc """
  Gets a single post.

  Raises `Ecto.NoResultsError` if the Post does not exist.

  ## Examples

      iex> get_post!(123)
      %Post{}

      iex> get_post!(456)
      ** (Ecto.NoResultsError)

  """
  def get_post!(id), do: Repo.get!(Post, id)

  # returns nil if not found
  def get_post(id) do
    Repo.get(Post, id)
  end
  
  def get_post_for_show!(id) do
    Repo.get!((from p in Post, preload: [user: ^(from u in User, select: [:id, :username])]), id)
    |> Post.render_text_to_markdown
  end

  @doc """
  Creates a post.

  ## Examples

      iex> create_post(%{field: value})
      {:ok, %Post{}}

      iex> create_post(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_post(attrs \\ %{}) do
    %Post{}
    |> Post.changeset(attrs)
    |> Repo.insert()
    |> after_post_inserted_actions
    |> after_post_change_actions
  end

  def create_root_post(attrs \\ %{}) do
    %Post{}
    |> Post.topic_root_post_changeset(attrs)
    |> Repo.insert()
    |> after_root_post_inserted_actions
    |> after_post_inserted_actions
    |> after_post_change_actions
  end

  def create_reply(attrs \\ %{}) do
    %Post{}
    |> Post.changeset(attrs)
    |> Repo.insert()
    |> after_post_inserted_actions
    |> after_post_change_actions
  end

  # TODO not used? we use update_post instead?
  # def edit_post(attrs \\ %{}) do
  #   %Post{}
  #   |> Post.edit_changeset(attrs)
  #   |> Repo.update()
  #   |> after_post_change_actions
  # end

  
  defp after_post_inserted_actions(create_post_res) do
    case create_post_res do # TODO could handle case in function signature
      {:ok, post} ->
        topic_inc_post_count(post.topic_id)
        topic_set_last_post(post)
        {:ok, post}
      {:error, changeset} ->
        {:error, changeset}
    end
  end

  defp after_root_post_inserted_actions(create_post_res) do
    case create_post_res do # TODO could handle case in function signature
      {:ok, post} ->
        topic_inc_root_post_count(post.topic_id)
        {:ok, post}
      {:error, changeset} ->
        {:error, changeset}
    end
  end
  
  @doc """
  Updates a post.

  ## Examples

      iex> update_post(post, %{field: new_value})
      {:ok, %Post{}}

      iex> update_post(post, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_post(%Post{} = post, attrs) do
    update_res = post
    |> Post.edit_changeset(attrs)
    |> Repo.update()
    |> after_post_change_actions
    
    case update_res do
      {:ok, post_after} ->
        edit_params = %{user_id: post_after.user_id,
                        post_id: post_after.id,
                        text_before: post.text}
        Ecto.Changeset.change(%PostEdit{}, edit_params)
        |> Repo.insert()
        
        {1, [%Post{edits_count: _new_edits_count}]} =
          from(p in Post, where: p.id == ^post_after.id, select: [:edits_count])
        |> Repo.update_all(inc: [edits_count: 1])
        
        {:ok, post_after}
      {:error, changeset} ->
        {:error, changeset}
    end
  end


  defp after_post_change_actions(create_post_res) do
    case create_post_res do # TODO could handle case in function signature
      {:ok, post} ->
        Macs.Notifications.do_notifications_for_post(post)
        {:ok, post}
      {:error, changeset} ->
        {:error, changeset}
    end
  end
  
  @doc """
  Deletes a post.

  ## Examples

      iex> delete_post(post)
      {:ok, %Post{}}

      iex> delete_post(post)
      {:error, %Ecto.Changeset{}}

  """
  def delete_post(%Post{} = post) do
    # note ProfileController.purge_user may also delete posts so should be in sync with this
    changeset = Ecto.Changeset.change(post, %{deleted_at: Macs.Util.naive_now()})
    Repo.update(changeset)
  end

  def undelete_post(%Post{} = post) do
    changeset = Ecto.Changeset.change(post, %{deleted_at: nil})
    Repo.update(changeset)
  end

  # after new topic or topic change
  # topic count may go down if topic has been hidden
  def category_refresh_stats(topic_category_id) do

    topic_count = Repo.one(from t in Topic, where: t.topic_category_id == ^topic_category_id, where: not t.hidden, select: count(t.id))

    %{id: last_topic_id} = Repo.one(from t in Topic, where: t.topic_category_id == ^topic_category_id, where: not t.hidden, order_by: [desc: :inserted_at], limit: 1, select: [:id])

    changeset =
      Ecto.Changeset.change(%TopicCategory{id: topic_category_id})
      |> Ecto.Changeset.put_change(:last_topic_id, last_topic_id)
      |> Ecto.Changeset.put_change(:topic_count, topic_count)
    Repo.update(changeset)
  end

  def topic_inc_post_count(topic_id) do
    {1, [%Topic{post_count: _new_topic_post_count}]} =
      from(t in Topic, where: t.id == ^topic_id, select: [:post_count])
      |> Repo.update_all(inc: [post_count: 1])
  end

  def topic_inc_root_post_count(topic_id) do
    {1, [%Topic{root_post_count: _new_topic_root_post_count}]} =
      from(t in Topic, where: t.id == ^topic_id, select: [:root_post_count])
      |> Repo.update_all(inc: [root_post_count: 1])
  end

  def topic_set_last_post(post) do
    changeset =
      Ecto.Changeset.change(%Topic{id: post.topic_id})
      |> Ecto.Changeset.put_change(:last_post_id,  post.id)

    Repo.update(changeset)
  end

  def topic_inc_view_count(topic_id) do
    {1, [%Topic{view_count: _new_topic_count}]} =
      from(t in Topic, where: t.id == ^topic_id, select: [:view_count])
      |> Repo.update_all(inc: [view_count: 1])
  end

  def get_user_profile_by_username(username) do
    user = Repo.get_by!(User, username: username)
  end


  def autocomplete_usernames(str_param) do
    username_maps = (from u in Macs.Accounts.User,
      where: fragment("starts_with(username, ?)", ^str_param),
      limit: 10,
      order_by: [asc: :username],
      select: [:username])
      |> Repo.all()
      |> Enum.map(fn user -> Map.take(user, [:username]) end)

  end
end
