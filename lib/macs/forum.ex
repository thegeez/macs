defmodule Macs.Forum do
  @moduledoc """
  The Forum context.
  """

  import Ecto.Query, warn: false
  alias Macs.Repo

  alias Macs.Forum.{Topic, TopicCategory, Post}
  alias Macs.Accounts.User

  def list_topics_for_category_paginate(category_id, params) do
    # Repo.all(from t in Topic, where: t.topic_category_id == ^category_id, order_by: [desc: :sticky, desc: :inserted_at], preload: [created_by_user: ^(from u in User, select: [:username])])
    query = from t in Topic, where: t.topic_category_id == ^category_id, order_by: [desc: :sticky, desc: :inserted_at], preload: [created_by_user: ^(from u in User, select: [:username]), last_post: ^(from p in Post, select: [:inserted_at, :user_id], preload: [user: ^(from u in User, select: [:username])])]
    opts = [total_count: Map.get(params, "total_count", nil)]
    params = Map.take(params, ["per_page", "page"])
    Repo.paginate(query, params, opts)
  end
  
  def list_topics_for_category(category_id) do
    # Repo.all(from t in Topic, where: t.topic_category_id == ^category_id, order_by: [desc: :sticky, desc: :inserted_at], preload: [created_by_user: ^(from u in User, select: [:username])])
    query = from t in Topic, where: t.topic_category_id == ^category_id, order_by: [desc: :sticky, desc: :inserted_at], preload: [created_by_user: ^(from u in User, select: [:username])]
    Repo.all(query)
  end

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
    topic = Repo.get!((from t in Topic, preload: [topic_category: ^(from tc in TopicCategory, select: [:id, :title, :slug])]), id)
    topic_inc_view_count(topic.id)
    topic
  end


  # fragment complains when using string variables due to injection risk, module field works
  @post_tree_raw_sql """
                     ((
                     select id,
                       text,
                       parent_post_id
                       from posts as p
                       where p.parent_post_id IS NULL
                       )
                     union all
                     (
                     select child.id,
                       child.text,
                       child.parent_post_id
                       from posts as child
                       join post_tree as parent on parent.id = child.parent_post_id
                     ))
                     """


  @rec_cte_post_children  """
            (
              WITH RECURSIVE tree AS (
              (SELECT
              id,
              text,
              parent_post_id
              FROM posts
              WHERE parent_post_id IS NULL
              LIMIT 10
              )
              UNION ALL

              SELECT
                  child.id,
                  child.text,
                  child.parent_post_id
                FROM
                posts AS child
                JOIN tree AS parent ON child.parent_post_id = parent.id
              )
              SELECT id, text, parent_post_id FROM tree
            )
            """


  @posts_tree_q """
  (
              WITH RECURSIVE posts_tree AS (
              (SELECT
              p.id,
              p.text,
              p.topic_id,
              p.parent_post_id,
              p.user_id,
              p.inserted_at
              FROM posts p
              where p.topic_id = 6 AND p.parent_post_id IS NULL AND p.id >= 886 ORDER BY p.id ASC LIMIT 3
              )
              UNION ALL

              SELECT
                  child.id,
                  child.text,
                  child.topic_id,
                  child.parent_post_id,
                  child.user_id,
                  child.inserted_at
                FROM
                posts AS child
                JOIN posts_tree AS parent ON child.parent_post_id = parent.id
              )
  
  SELECT * FROM posts_tree
  )
  """

  @topic_posts_per_page 17

  def post_trees_for_topic(topic_id, before_after_params) do
    topic_id_int = String.to_integer(topic_id)

    # q = (from p in Post, where: p.topic_id == ^topic_id_int,  preload: [:user])
    # |> apply_before_after(before_after_params)
    # #|> limit(@topic_posts_per_page)
    # |> recursive_ctes(true)
    # |> with_cte("post_tree", as: fragment(@post_tree_raw_sql))

    # q = (from p in Post, where: p.topic_id == ^topic_id_int, where: is_nil(p.parent_post_id), limit: 10,  preload: [:user])
    # |> recursive_ctes(true)
    # |> with_cte("post_tree", as: fragment(@post_tree_raw_sql))
    # |> preload([:user])

    # Repo.all(q)


    # q = (from p in Post,
    #   where: p.topic_id == ^topic_id_int,
    #   where: is_nil(p.parent_post_id),
    #   limit: 10,
    #   left_join: cte in fragment(@rec_cte_post_children),
    #   where: p.id == cte.parent_post_id,
      
    #   preload: [:user])
    # Repo.all(q)

    # q = (from p in Post,
    #   where: p.topic_id == ^topic_id_int,
    #   where: is_nil(p.parent_post_id),
    #   limit: 15
    #   )
    #   |> recursive_ctes(true)
    # |> with_cte("post_tree", as: fragment(@post_tree_raw_sql))
    # |> join(:left, [p], c in "post_tree", on: c.id == p.id)
    # |> preload([:user])

    # res = Repo.all(q)


    # q = (from p in Post,
    #   where: p.topic_id == ^topic_id_int)
    # |> join(:inner, [p], cp in fragment(@rec_cte_post_children))
    # |> preload([:user])


    {:ok, raw_q_res} = Ecto.Adapters.SQL.query(Macs.Repo, @posts_tree_q)

    rows = raw_q_res.rows
    columns = raw_q_res.columns
    
    models = Enum.map(rows, fn row ->
      Repo.load(Post, {columns, row})
    end)

    models = Repo.preload(models, [:user])

    
    require Logger
    Logger.warn("Hmm #{inspect(raw_q_res)}")
    
    models
  end

  defp apply_before_after(query, before_after_params) do
    # case before_after_params do
    #   %{"before" => before} -> where(query, [p], p.id > ^before)
    #   _ -> query
    # end
    query
    # |> where([p], is_nil(p.parent_post_id))
    #|> where([p], is_nil(p.parent_post_id) and p.id > 19)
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
        category_inc_topic_count(topic)
        category_set_last_topic(topic)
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
  end

  def create_root_post(attrs \\ %{}) do
    %Post{}
    |> Post.topic_root_post_changeset(attrs)
    |> Repo.insert()
    |> after_post_inserted_actions
  end
  
  
  def create_reply(attrs \\ %{}) do
    %Post{}
    |> Post.changeset(attrs)
    |> Repo.insert()
    |> after_post_inserted_actions
  end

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
  
  
  @doc """
  Updates a post.

  ## Examples

      iex> update_post(post, %{field: new_value})
      {:ok, %Post{}}

      iex> update_post(post, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_post(%Post{} = post, attrs) do
    post
    |> Post.changeset(attrs)
    |> Repo.update()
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
    Repo.delete(post)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking post changes.

  ## Examples

      iex> change_post(post)
      %Ecto.Changeset{data: %Post{}}

  """
  def change_post(%Post{} = post, attrs \\ %{}) do
    Post.changeset(post, attrs)
  end


  def category_inc_topic_count(topic) do
    {1, [%TopicCategory{topic_count: _new_topic_count}]} =
      from(c in TopicCategory, where: c.id == ^topic.topic_category_id, select: [:topic_count])
      |> Repo.update_all(inc: [topic_count: 1])
  end
  # Macs.Repo.get!(Macs.Forum.TopicCategory,2)
  # Macs.Repo.get!(Macs.Forum.Topic,1)
  def category_set_last_topic(topic) do
    changeset =
      Ecto.Changeset.change(%TopicCategory{id: topic.topic_category_id})
      |> Ecto.Changeset.put_change(:last_topic_id,  topic.id)

    Repo.update(changeset)
  end

  def topic_inc_post_count(topic_id) do
    {1, [%Topic{post_count: _new_topic_count}]} =
      from(t in Topic, where: t.id == ^topic_id, select: [:post_count])
      |> Repo.update_all(inc: [post_count: 1])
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
  
end
