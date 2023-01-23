
raise "THIS IS DANGEROUS, will delete things!"

events = Macs.Repo.all(Macs.Calendar.Event)


IO.puts("event count: #{length(events)}")

event = Enum.at(events,0)

IO.puts("event #{inspect(event)}")

import Ecto.Query

del_event = fn event ->
  res = Macs.Repo.transaction(fn repo ->
  event = repo.get(Macs.Calendar.Event, event.id)
  |> repo.preload([post_tree: [posts: [:post_edit]],
                   user_joins: [post_tree: [posts: [:post_edit]]]])

  event_ids = Enum.map(events, fn e -> e.id end)
  
  posts = Enum.concat(event.post_tree.posts, Enum.flat_map(event.user_joins, fn ce ->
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
  repo.delete(event.post_tree)

  calendar_event_ids = Enum.map(event.user_joins, fn ce -> ce.id end)
  repo.delete_all(Macs.Calendar.CalendarEvent |> where([ce], ce.id in ^calendar_event_ids))

  repo.delete_all(Macs.Util.Report |> where([r], r.event_id in ^event_ids))
  
  # todo also delete event_slug_changed (with recursive cte to find whole linked list)
  repo.delete(event)

  end)
end

res = Enum.map(events, fn event ->
  #IO.puts("event #{inspect(event)}")
  del_event.(event)
end)

IO.puts("res #{inspect(res)}")


cal_events = Macs.Repo.all(Macs.Calendar.CalendarEvent)
IO.puts("cal_events length #{length(cal_events)}")
IO.puts("cal_events? #{inspect(cal_events)}")
