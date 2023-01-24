defmodule MacsWeb.UserNotificationsController do
  use MacsWeb, :controller

  import Ecto.Query

  alias Macs.Repo
  alias Macs.Accounts.User
  alias Macs.Util.Notification

  def show(conn, params) do
    user = conn.assigns.current_user

    user_query = (from u in Macs.Accounts.User, select: [:username, :is_blocked, :deleted_at])

    notifications_query = (from n in Notification,
      where: n.user_id == ^user.id,
      order_by: [desc: :id],
      preload: [post: [post_tree: [:topic],
                       user: ^user_query],
                topic: [created_by_user: ^user_query],
                event: [created_by_user: ^user_query]
               ]
    )

    notifications_query = if params["read"] do
      notifications_query
    else
      where(notifications_query, [n], is_nil(n.read_at))
    end

    {notifications, pagination} = Repo.paginate(notifications_query, params)
    notifications = Enum.map(notifications, fn notification ->
      if %{post: post} = notification do
        Map.put(notification, :post, Macs.Postings.Post.render_text_to_markdown(post))
      else
        notification
      end
    end)
    render(conn, "show.html", conn: conn, notifications: notifications, pagination: pagination)
  end

  def mark_all_read(conn, _params) do

    %{id: user_id} = user = conn.assigns.current_user

    read_at_now = Macs.Util.naive_now()

    from(n in Notification, where: n.user_id == ^user_id, update: [set: [read_at: ^read_at_now]])
    |> Repo.update_all([])

    {:ok, _user} = Ecto.Changeset.change(user, %{notification_count: 0})
    |> Repo.update()

    conn
    |> put_flash(:info, "All notifications marked as read")
    |> redirect(to: Routes.user_notifications_path(conn, :show, conn.query_params))
  end


  plug :get_notification when action in [:mark_read, :mark_unread,
                                         :view_mark_read]

  defp get_notification(conn, _opts) do
    %{"notification_id" => notification_id} = conn.params
    notification = Repo.get!(Notification, notification_id)

    assign(conn, :notification, notification)
  end

  def mark_read(conn, %{"notification_id" => _notification_id} = params) do
    mark_read_at(conn, params, true)
    |> put_flash(:info, "Notification marked as read")
    |> redirect(to: Routes.user_notifications_path(conn, :show, conn.query_params))
  end

  def mark_unread(conn, %{"notification_id" => _notification_id} = params) do
    mark_read_at(conn, params, nil)
    |> put_flash(:info, "Notification marked as unread")
    |> redirect(to: Routes.user_notifications_path(conn, :show, conn.query_params))
  end

  def view_mark_read(conn, %{"notification_id" => _notification_id, "next_to" => next_to} = params) do
    mark_read_at(conn, params, true)
    |> redirect(to: next_to)
  end

  def mark_read_at(conn, _params, set_read) do
    notification = conn.assigns.notification

    if (notification.read_at && true) == set_read do
      # settings is already as desired
      conn
    else
      read_at = if set_read do
        Macs.Util.naive_now()
      else
        nil
      end

      changeset = Ecto.Changeset.change(notification, %{read_at: read_at})
      {:ok, notification} = Repo.update(changeset)

      count_diff = if set_read do -1 else 1 end

      {1, [%User{notification_count: _new_notification_count}]} =
        from(u in User, where: u.id == ^notification.user_id, select: [:notification_count])
      |> Repo.update_all(inc: [notification_count: count_diff])

      conn
    end
  end

end
