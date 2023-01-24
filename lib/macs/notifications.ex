defmodule Macs.Notifications do
  @moduledoc """
  Notifications
  """

  import Ecto.Query, warn: false
  alias Macs.Repo

  alias Macs.Accounts.User

  alias Macs.Util.Notification

  def do_notifications(nil, change_map), do: nil
  def do_notifications(text, change_map) do
    # change_map needs :<TYPE>_id and :notification_type

    
    results = Regex.scan(~r/@(\w+)/, text)

    # results = [["@username1", "username1"], ["@username2", "username2"], so unwrap
    mentioned_usernames = Enum.map(results, fn [_at_username, username] -> username end)

    if length(mentioned_usernames) > 0 do
      # %{<username> => user_id}
      # this also handles duplicate mentions due to key on username
      existing_username_user_id = Repo.all(from u in Macs.Accounts.User, where: u.username in ^mentioned_usernames)
      |> Enum.reduce(%{}, fn user, acc ->
        Map.put(acc, user.username, user.id)
      end)

      inserted_at = Macs.Util.naive_now()

      notifications = Enum.map(Map.to_list(existing_username_user_id), fn {_username, user_id} ->
        Notification.changeset(%Notification{}, Map.merge(%{user_id: user_id}, change_map))
      end)
      |> Enum.filter(fn notification_changeset ->
        # ignore invalid ones, no way to repair those
        notification_changeset.valid?()
      end)
      |> Enum.map(fn notification_changeset ->
        notification_changeset.changes
        |> Map.put(:inserted_at, inserted_at)
        |> Map.put(:updated_at, inserted_at)
      end)

      # duplicate notification will not be inserted due to unique index and on_conflict: :nothing
      {_n, inserted_notifications} = Repo.insert_all(Notification, notifications,
        on_conflict: :nothing,
        returning: [:user_id])

      to_bump_inserted_notification_user_ids = inserted_notifications
      |> Enum.map(fn notif -> notif.user_id end)

      (from u in User, where: u.id in ^to_bump_inserted_notification_user_ids)
      |> Repo.update_all(inc: [notification_count: 1])

      nil
    else
      nil
    end
  end

  def do_notifications_for_post(post) do
    text = post.text
    change_map = %{post_id: post.id,
                   notification_type: "POST_MENTION"}
    do_notifications(text, change_map)
  end

  def do_notifications_for_event(event) do
    text = event.body
    change_map = %{event_id: event.id,
                   notification_type: "EVENT_MENTION"}
    do_notifications(text, change_map)
  end

end
