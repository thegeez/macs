IO.puts("hello world")

import Ecto.Query

user = Macs.Accounts.get_user_by_username("userone")
if !user do raise "userone not found" end

event_title = "Lets add some tags!"
event_date = "2023-08-14"
start_time = "20:30"
event_body = "Some text"
event_slug = String.replace(event_date, ~r/-/, "") <> "_" <> Macs.Util.slugify(event_title)


del_event = fn event ->
  res = Macs.Repo.transaction(fn repo ->
  event = repo.get(Macs.Calendar.Event, event.id)
  |> repo.preload([post_tree: [posts: [:post_edit]],
                   user_joins: [post_tree: [posts: [:post_edit]]]])

  post_tree_posts = if pt = event.post_tree do
    Map.get(pt, :posts, [])
  else
    []
  end
  
  posts = Enum.concat(post_tree_posts, Enum.flat_map(event.user_joins, fn ce ->
        if pt = ce.post_tree do
          pt.posts
        else
          []
        end
      end))
  
  post_edit_ids = Enum.flat_map(posts, fn post ->
    Enum.map(post.post_edit, fn post_edit -> post_edit.id end)
  end)
  repo.delete_all(Macs.Postings.PostEdit |> where([pe], pe.id in ^post_edit_ids))

  post_ids = Enum.map(posts, fn post -> post.id end)
  repo.delete_all(Macs.Util.Notification |> where([n], n.post_id in ^post_ids))

  repo.delete_all(Macs.Postings.Post |> where([p], p.id in ^post_ids))

  post_tree_ids = Enum.flat_map(event.user_joins, fn ce -> if pt = ce.post_tree do [pt.id] else [] end end)
  repo.delete_all(Macs.Postings.PostTree |> where([pt], pt.id in ^post_tree_ids))
  if pt = event.post_tree do
    repo.delete(event.post_tree)
  end

  calendar_event_ids = Enum.map(event.user_joins, fn ce -> ce.id end)
  repo.delete_all(Macs.Calendar.CalendarEvent |> where([ce], ce.id in ^calendar_event_ids))

  repo.delete_all(Macs.Util.Report |> where([r], r.event_id == ^event.id))

  repo.delete_all(Macs.Taggable.Tagging |> where([tg], tg.event_id == ^event.id))
  
  # todo also delete event_slug_changed (with recursive cte to find whole linked list)
  repo.delete(event)

  end)
end



IO.puts("delete existing if any")
del_res = if existing = Macs.Repo.one(Macs.Calendar.Event |> where([e], e.slug == ^event_slug)) do
  del_event.(existing)
end
IO.puts(inspect(del_res))

tags_join = "hello, noop, boom, improv, lol"

event_params = %{"created_by_user_id" => user.id,
                 "title" => event_title,
                 "event_date" => event_date,
                 "start_time" => start_time,
                 "body" => event_body,
                 "tags_join" => tags_join,
                 "post_on_frontpage_calendar" => "true"}

{:ok, res} = Macs.Calendar.create_event(event_params)
res = res |> Macs.Repo.preload([:tags])
IO.puts("create event")
IO.inspect(res)

# event = Macs.Repo.one(Macs.Calendar.Event |> where([e], e.slug == ^event_slug))
# IO.puts(inspect(event))


# tags_strs = tags_join
# |> String.split(",", trim: true)
# |> Enum.map(&String.trim/1)

# IO.puts("tags_strs #{inspect(tags_strs)}")

# existing_tag_id_by_name = Macs.Repo.all(Macs.Taggable.Tag |> where([t], t.name in ^tags_strs))
# |> Enum.reduce(%{}, fn tag, acc -> Map.put(acc, tag.name, tag.id) end)
# IO.puts("existing_tags")
# IO.puts(inspect(existing_tag_id_by_name))

# tag_id_by_name = Enum.reduce_while(tags_strs, %{}, fn tag_str, acc ->
#   if existing_id = Map.get(existing_tag_id_by_name, tag_str) do
#     {:cont, Map.put(acc, tag_str, existing_id)}
#   else
#     tag_attrs = %{name: tag_str}
#     tag_cs = Macs.Taggable.Tag.changeset(%Macs.Taggable.Tag{}, tag_attrs)
#     case Macs.Repo.insert(tag_cs) do
#       {:ok, tag} -> {:cont, Map.put(acc, tag_str, tag.id)}
#       {:error, tag_changeset} -> {:halt, tag_str}
#     end
#   end
# end)

# if is_binary(tag_id_by_name) do raise "Invalid tag: #{tag_id_by_name}" end


# tagging_entries = Enum.map(tag_id_by_name, fn {_tag_name, tag_id} ->
#   ndt = NaiveDateTime.utc_now() |> NaiveDateTime.truncate(:second)
#   %{event_id: event.id,
#     tag_id: tag_id,
#     inserted_at: ndt,
#     updated_at: ndt
#   }
# end)
# tagging_inserts = Macs.Repo.insert_all(Macs.Taggable.Tagging, tagging_entries, on_conflict: :nothing)

# IO.puts(inspect(tagging_inserts))



event = Macs.Repo.one(Macs.Calendar.Event |> where([e], e.slug == ^event_slug))
|> Macs.Repo.preload([:tags])
IO.puts(inspect(Enum.map(event.tags, fn t -> t.name end)))

event = Macs.Calendar.event_for_show(event_slug, nil)
IO.puts(event.tags_join)

IO.inspect(event)

update_event_params = %{
  "event_date" => event.event_date,
  "tags_join" => "hello, lolwhat, another"}

{:ok, res_event} = Macs.Calendar.update_event(event, update_event_params)

IO.inspect(res_event)

event = Macs.Calendar.event_for_show(event_slug, nil)
IO.puts("res after")
IO.inspect(Enum.map((event |> Macs.Repo.preload([:tags])).tags, fn t -> t.name end))


event_with_tags = Macs.Calendar.Event
|> where([e], e.id == ^event.id)
|> join(:left, [e], u in assoc(e, :created_by_user))
|> select_merge([e, u], %{created_by_user: %{username: u.username}})
|> join(:left,[e, u], t in assoc(e,:tags))
|> group_by([e, u, t], [e.id, u.username])
|> select_merge([e, u, t], %{tags_join: fragment("string_agg(?,?)", t.name, ",")})
|> Macs.Repo.all

IO.inspect(event_with_tags)
