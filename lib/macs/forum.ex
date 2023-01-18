defmodule Macs.Forum do
  @moduledoc """
  The Forum context.
  """

  import Ecto.Query, warn: false
  alias Macs.Repo

  alias Macs.Forum.Topic
  alias Macs.Forum.TopicCategory

  alias Macs.Postings

  alias Macs.Postings.PostTree
  alias Macs.Postings.Post

  alias Macs.Accounts.User

  def list_topics_for_category_paginate(category_id, params) do
    # Repo.all(from t in Topic, where: t.topic_category_id == ^category_id, order_by: [desc: :sticky, desc: :inserted_at], preload: [created_by_user: ^(from u in User, select: [:username])])
    query = from t in Topic, where: t.topic_category_id == ^category_id,
      where: not t.hidden,
      order_by: [desc: :sticky, desc: :inserted_at],
      preload: [created_by_user: ^(from u in User, select: [:username]),
                last_post: ^(from p in Post, select: [:inserted_at, :user_id], preload: [user: ^(from u in User, select: [:username])])]
    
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
      preload: [
        :post_tree,
        topic_category: ^(from tc in TopicCategory, select: [:id, :title, :slug]),
        created_by_user: ^(from u in User, select: [:id, :username])
      ]
    ), id)
    topic_inc_view_count(topic.id)
    topic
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

    # TODO make transaction include all the post post-processing
    
    topic_cs = Topic.create_topic_changeset(%Topic{}, attrs)

    post_cs = Post.topic_first_post_changeset(%Post{}, %{"text" => attrs["post"], "user" => attrs["created_by_user"]})

    trans_op_res = Ecto.Multi.new()
    |> Ecto.Multi.insert(:topic, topic_cs)
    |> Ecto.Multi.insert(:post_tree, fn %{topic: topic} ->
      Ecto.Changeset.change(%PostTree{}, %{topic_id: topic.id})
    end)
    |> Ecto.Multi.insert(:post, fn %{topic: _topic, post_tree: post_tree} ->
      Ecto.Changeset.change(post_cs, %{post_tree_id: post_tree.id})
    end)
    |> Macs.Repo.transaction

    case trans_op_res do
      {:ok, %{topic: topic, post: post}} ->
        category_refresh_stats(topic.topic_category_id)

        {:ok, post}
        |> Postings.after_root_post_inserted_actions
        |> Postings.after_post_inserted_actions
        |> Postings.after_post_change_actions
        
        {:ok, topic}
      {:error, :topic, topic_changeset, _changes_so_far} ->
        # move slug not unique error to title error "title too similar to an existing title"
        topic_changeset = if topic_changeset.errors[:slug] && !topic_changeset.errors[:title] do
          # do not add this error if title already has error such as too short
          Ecto.Changeset.add_error(topic_changeset, :title, "title is too similar to an existing title")
        else
          topic_changeset
        end
        topic_changeset = post_changeset_error_to_topic_changeset(topic_changeset, post_cs)
        {:error, topic_changeset}
      {:error, :post, post_changeset, _changes_so_far} ->
        topic_cs = post_changeset_error_to_topic_changeset(topic_cs, post_changeset)

        Ecto.Changeset.apply_action(topic_cs, :insert) # will be {:error, topic_cs} with action set so post error renders
    end
  end


  defp post_changeset_error_to_topic_changeset(topic_changeset, post_changeset) do
    text_error_in_post = !post_changeset.valid? && post_changeset.errors[:text]
    topic_changeset = if text_error_in_post do
      Ecto.Changeset.add_error(topic_changeset, :post, elem(text_error_in_post,0), elem(text_error_in_post, 1))
    else
      topic_changeset
    end
    topic_changeset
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

  def topic_inc_view_count(topic_id) do
    {1, [%Topic{view_count: _new_topic_count}]} =
      from(t in Topic, where: t.id == ^topic_id, select: [:view_count])
      |> Repo.update_all(inc: [view_count: 1])
  end

  def get_user_profile_by_username(username) do
    user = Repo.get_by!(User, username: username)
    user
  end


  def autocomplete_usernames(str_param) do
    username_maps = (from u in Macs.Accounts.User,
      where: fragment("starts_with(username, ?)", ^str_param),
      limit: 10,
      order_by: [asc: :username],
      select: [:username])
      |> Repo.all()
      |> Enum.map(fn user -> Map.take(user, [:username]) end)

    username_maps
  end
end
