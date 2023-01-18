defmodule Macs.Postings do
  @moduledoc """
  The Forum context.
  """

  import Ecto.Query, warn: false
  alias Macs.Repo

  alias Macs.Forum.Topic

  alias Macs.Postings.PostTree
  alias Macs.Postings.Post
  alias Macs.Postings.PostEdit

  alias Macs.Calendar.Event
  alias Macs.Calendar.CalendarEvent
  
  alias Macs.Accounts.User

  import Macs.Util, only: [parse_page_n_param: 1, parse_per_page_n_param: 1]

  # fragment complains when using string variables due to injection risk, module field works
  @posts_tree_q """
                (
                  WITH RECURSIVE posts_tree AS (
                  (SELECT
                    p.id,
                    p.text,
                    p.post_tree_id,
                    p.parent_post_id,
                    p.user_id,
                    p.edits_count,
                    p.deleted_at,
                    p.inserted_at
                   FROM posts p
                   where p.post_tree_id = _POST_TREE_ID_ AND p.parent_post_id IS NULL ORDER BY p.id ASC _OFFSET_ LIMIT _LIMIT_
                  )
                  UNION ALL
                 SELECT
                  child.id,
                  child.text,
                  child.post_tree_id,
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

  @post_tree_posts_per_page 10
  def post_tree_posts_per_page do
    @post_tree_posts_per_page
  end

  defp posts_tree_q(post_tree_id_int, page_n, per_page_n) do
    # todo post_tree is now from our data only, so always safe?
    post_tree_id_int = abs(post_tree_id_int) # TODO proper check that topic_id is an integer
    post_tree_id_str = "#{post_tree_id_int}"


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
    |> String.replace("_POST_TREE_ID_", post_tree_id_str)
    |> String.replace("_LIMIT_", "#{ per_page_n }")
    |> String.replace("_OFFSET_", offset)
  end

  def root_posts_for_post_tree(post_tree_id, params) do
    page_n = parse_page_n_param(params)

    per_page_n = parse_per_page_n_param(params)

    require Logger
    Logger.warn("Here it's #{page_n} and #{per_page_n}")
    
    {:ok, raw_q_res} = Ecto.Adapters.SQL.query(Macs.Repo, posts_tree_q(post_tree_id, page_n, per_page_n))

    rows = raw_q_res.rows
    columns = raw_q_res.columns

    models = Enum.map(rows, fn row ->
      Repo.load(Post, {columns, row})
      |> Post.render_text_to_markdown
    end)

    models = Repo.preload(models, [:user])

    models
    |> Macs.Util.list_to_tree
  end


  def last_page_for_post_tree_after_new_root_post(post_tree) do
    root_post_count = post_tree.root_post_count + 1 # assume topic has not been updated
    per_page_n = @post_tree_posts_per_page
    {max(1, div(root_post_count - 1, per_page_n) + 1), per_page_n}
  end
  

  @post_row_number_q """
  WITH numbered_table AS (
  SELECT p.id,
  ROW_NUMBER() over(ORDER BY id ASC) as row_n

  FROM posts p WHERE p.post_tree_id = $2 AND p.parent_post_id IS NULL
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
  def page_index_in_post_tree_for_post(post_tree_id, post_id, per_page) do
    # find root_parent of post_id
    # find rank in topic
    # div by per page

    post_tree_id_int = abs(post_tree_id) # verify it's an int
    post_id_int = abs(post_id) # verify it's an int

    {:ok, raw_q_res} = Ecto.Adapters.SQL.query(Macs.Repo, @post_row_number_q, [post_id_int, post_tree_id_int])

    %Postgrex.Result{num_rows: 1, rows: [[_root_post_id_int, post_row_number]]} = raw_q_res

    # post row number starts at 1
    # page_n starts at 1
    page_n = floor((post_row_number - 1) / per_page) + 1
    page_n
  end

  def get_post_for_show!(id) do
    user_q = (from u in User, select: [:id, :username])
    Repo.get!((from p in Post, preload: [
          post_tree: [
            :event,
            topic: [:topic_category],
            calendar_event: [:event, user: ^user_q]
          ],
          user: ^user_q]), id)
    |> Post.render_text_to_markdown
  end

  def create_root_post(attrs \\ %{}, post_tree) do
    trans_res = Repo.transaction(fn ->
      %Post{}
      |> Post.post_tree_root_post_changeset(attrs)
      |> Repo.insert()
      |> then(fn res ->
        case res do
          {:ok, post} ->
            {:ok, Map.put(post, :post_tree, post_tree)}
          _ -> res
        end
      end)
      |> after_root_post_inserted_actions
      |> after_post_inserted_actions
      |> after_post_change_actions
    end)
    case trans_res do
      {:ok, {:ok, post}} ->
        {page_n, per_page_n} = last_page_for_post_tree_after_new_root_post(post_tree)
        page_params = %{page: page_n, per_page: per_page_n}
        
        {:ok, post, page_params}
      {:ok, {:error, changeset}} -> {:error, changeset}
      {:error, {:error, changeset}} -> {:error, changeset}
    end
  end

  def create_reply(attrs \\ %{}) do
    %Post{}
    |> Post.changeset(attrs)
    |> Repo.insert()
    |> after_post_inserted_actions
    |> after_post_change_actions
  end

  def after_post_inserted_actions(create_post_res) do
    case create_post_res do # TODO could handle case in function signature
      {:ok, post} ->
        post = post
        |> Repo.preload([post_tree: [:topic, :event, :calendar_event]])

        cond do
          topic = post.post_tree.topic ->
            topic_id = topic.id
            topic_inc_post_count(topic_id)
            topic_set_last_post(post.id, topic_id)
          event = post.post_tree.event ->
            event_inc_post_count(event.id)
          calendar_event = post.post_tree.calendar_event ->
            calendar_event_inc_post_count(calendar_event.id)
        end
        {:ok, post}
      {:error, changeset} ->
        {:error, changeset}
    end
  end

  def after_post_change_actions(create_post_res) do
    case create_post_res do # TODO could handle case in function signature
      {:ok, post} ->
        Macs.Notifications.do_notifications_for_post(post)
        {:ok, post}
      {:error, changeset} ->
        {:error, changeset}
    end
  end

  def after_root_post_inserted_actions(create_post_res) do
    case create_post_res do # TODO could handle case in function signature
      {:ok, post} ->
        post_tree_inc_root_post_count(post.post_tree_id)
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

    case update_res do
      {:ok, post_after} ->
        made_changes = post_after != post
        if made_changes do
          edit_params = %{user_id: post_after.user_id,
                          post_id: post_after.id,
                          text_before: post.text}
          Ecto.Changeset.change(%PostEdit{}, edit_params)
          |> Repo.insert()

          {1, [%Post{edits_count: _new_edits_count}]} =
            from(p in Post, where: p.id == ^post_after.id, select: [:edits_count])
          |> Repo.update_all(inc: [edits_count: 1])

          {:ok, post_after}
          |> after_post_change_actions
        else
          {:ok, post_after}
        end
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

  def topic_inc_post_count(topic_id) do
    {1, [%Topic{post_count: _new_topic_post_count}]} =
      from(t in Topic, where: t.id == ^topic_id, select: [:post_count])
      |> Repo.update_all(inc: [post_count: 1])
  end

  def event_inc_post_count(event_id) do
    {1, [%Event{post_count: _new_topic_post_count}]} =
      from(e in Event, where: e.id == ^event_id, select: [:post_count])
      |> Repo.update_all(inc: [post_count: 1])
  end

  def calendar_event_inc_post_count(calendar_event_id) do
    {1, [%CalendarEvent{post_count: _new_topic_post_count}]} =
      from(ce in CalendarEvent, where: ce.id == ^calendar_event_id, select: [:post_count])
      |> Repo.update_all(inc: [post_count: 1])
  end
 
  def post_tree_inc_root_post_count(post_tree_id) do
    {1, [%PostTree{root_post_count: _new_post_tree_root_post_count}]} =
      from(pt in PostTree, where: pt.id == ^post_tree_id, select: [:root_post_count])
      |> Repo.update_all(inc: [root_post_count: 1])
  end

  def topic_set_last_post(post_id, topic_id) do
    changeset =
      Ecto.Changeset.change(%Topic{id: topic_id})
      |> Ecto.Changeset.put_change(:last_post_id,  post_id)

    Repo.update(changeset)
  end

end
