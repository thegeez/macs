defmodule MacsWeb.ProfileController do
  use MacsWeb, :controller

  import Ecto.Query, warn: false
  alias Macs.Repo

  alias Macs.Forum
  alias Macs.Forum.{Topic, Post}
  alias Macs.Accounts
  alias Macs.Accounts.User

  alias Macs.Calendar.Event

  def show(conn, %{"username" => username}) do
    profile = Forum.get_user_profile_by_username(username)

    #events = Macs.Repo.all(Event, created_by_user_id: profile.id)

    # events = from(e in Event,  where: e.created_by_user_id == ^profile.id)
    # |> Repo.all

    # calendar_id = 1

    # cals = from(c in Macs.Calendar.Calendar)
    # |> where([c], c.id == ^calendar_id)
    # |> join(:left, [c], ce in Macs.Calendar.CalendarEvent, on: c.id == ce.calendar_id)
    # |> join(:left, [c, ce], e in Macs.Calendar.Event, on: ce.event_id == e.id)
    # |> select([c, ce, e], {e, ce.ref_type})
    # |> Macs.Repo.all()

    events = from(ce in Macs.Calendar.CalendarEvent)
    |> where([ce], ce.user_id == ^profile.id)
    |> join(:left, [ce], e in Macs.Calendar.Event, on: ce.event_id == e.id)
    |> join(:left, [ce, e], u in Macs.Accounts.User, on: ce.user_id == u.id)
    |> select([ce, e, u], {ce, e, u.username})
    |> Macs.Repo.all()
    |> Enum.map(fn {ce, e, username} ->
      ce = if ce && username do Map.put(ce, :user, %Macs.Accounts.User{username: username}) else ce end
      Map.put(e, :calendar_event, ce)

    end)

    
    render(conn, "index.html",
      profile: profile,
      events: events)
  end

  def show_activity(conn, %{"username" => username}) do
    profile = Forum.get_user_profile_by_username(username)

    topics_query = (from t in Topic, where: t.created_by_user_id == ^profile.id)

    query_params = conn.query_params

    {topics, topics_pagination} = Repo.scoped_paginate(topics_query, query_params, "topic")

    posts_query = (from p in Post, where: p.user_id == ^profile.id, preload: [post_tree: [:topic]])
    {posts, posts_pagination} = Repo.scoped_paginate(posts_query, query_params, "posts")

    posts = Enum.map(posts, fn post ->
      post
      |> Map.put(:user, profile)
      |> Post.render_text_to_markdown
    end)


    profile = profile
    |> Map.put(:topics, topics)
    |> Map.put(:topics_pagination, topics_pagination)
    |> Map.put(:posts, posts)
    |> Map.put(:posts_pagination, posts_pagination)

    render(conn, "activity.html", profile: profile)
  end

  def purge_user(conn, %{"username" => username}) do
    # delete all posts by username
    # set user deleted_at and username to [deleted]

    current_user = conn.assigns.current_user
    if current_user && (username == current_user.username || current_user.is_master) do
      {:ok, %{id: user_id} = user} = Accounts.get_user_by_username(username: username)

      now_dt = NaiveDateTime.truncate(NaiveDateTime.utc_now(), :second)
      all_posts_by_user_q = (from p in Post, where: p.user_id == ^user_id)
      {deleted_posts_count, _dt} = Repo.update_all(all_posts_by_user_q, set: [deleted_at: now_dt])

      # username is not valid in a changeset, so bypass that
      Repo.update_all((from u in User, where: u.id == ^user_id), [set: [deleted_at: now_dt],
                                                                  set: [username: "[deleted]"]
                                                                  #, set: [email: "[deleted]"] # TODO batch op with cron
                                                                 ])

      # deleting usertokens logs out the user
      Macs.Accounts.UserToken.user_and_contexts_query(user, :all)
      |> Repo.delete_all()

      text(conn, "The user with username: #{user.username} and all its #{deleted_posts_count} posts have been deleted.")
    else
      text(conn, "Not allowed")
    end
  end
end
