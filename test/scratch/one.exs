defmodule Scratch.One do
  use Macs.DataCase

  alias Macs.Forum

  #alias Macs.Forum.Topic

  #import Macs.ForumFixtures


  describe "topics" do
    test "First test" do

      require Logger

      # user = Macs.AccountsFixtures.user_fixture()

      # category = Macs.ForumFixtures.topic_category_fixture()

      # post_text = "Some post text"
      
      # attrs = %{"title" => "Some topic title",
      #           "post" => post_text,
      #           "created_by_user" => user,
      #           "topic_category_id" => category.id}
      # cs = Topic.create_topic_changeset(%Topic{}, attrs)
      # # Logger.warn("cs: #{inspect(cs)}")
      # assert cs.valid?
      # assert {:ok, topic} = Forum.create_topic(attrs)

      # # Logger.warn("topic: #{inspect(topic)}")
      # posts = Repo.all(Macs.Postings.Post)
      # posts = Repo.preload(posts, [:user, post_tree: [topic: :topic_category]])
      # post = hd posts
      # # Logger.warn("posts: #{inspect(posts)}")
      # assert post.text == post_text
      # assert post.post_tree.topic_id == topic.id
      # assert post.user_id == topic.created_by_user_id

      # Logger.warn("Hello!")
      # not_cs = Macs.Util.Notification.changeset(%Macs.Util.Notification{}, %{user_id: user.id,
      #                                                                        post_id: post.id,
      #                                                                        notification_type: "POST_MENTION"})
      
      # res = not_cs
      # |> Repo.insert()
      # Logger.warn("res #{inspect(res)}")

      # res2 = not_cs
      # |> Repo.insert()
      # Logger.warn("res2 #{inspect(res2)}")

      # Logger.warn("Hello!")
      # post = %{id: post.id,
      #          text: "Hello to @userone and @#{user.username} and @haha and @"}
      
      # nots = Macs.Notifications.do_notifications_for_post(post)
      # Logger.warn("users in post: #{inspect(nots)}")

      # nots2 = Macs.Notifications.do_notifications_for_post(post)
      # Logger.warn("users in post: #{inspect(nots2)}")

      # text = "Hello to @userone and @haha ![](https://wtf)"
      # text = "@userone and @haha ![](https://wtf)"

      # require Integer
      
      # res = Regex.split(~r/@(?<username>\w+)/, text, on: [:username], include_captures: true)
      # res2 = for {piece, i} <- Enum.with_index(res), into: [] do
      #   if Integer.is_odd(i) do
      #     ["TODO" <> piece]
      #   else
      #     piece
      #   end
      # end
      # Logger.warn(inspect(res2))


      # Logger.warn("Check put_assoc/cast_assoc vs multi transact")

      # attrs = %{"post" =>  "Body of first post",
      #           "created_by_user" => user,
      #           "title" => "First topic title",
      #           "topic_category_id" => 1,
      #          }
      
      # topic_op_res = %Macs.Forum.Topic{}
      # |> Macs.Forum.Topic.create_topic_changeset(attrs)
      # |> Macs.Repo.insert()

      # Logger.warn("topic_op_res #{inspect(topic_op_res)}")

      # conclusion put_assoc uses same transcation as doing a multi


      Logger.warn("Hello!")
      
      # day_blocks = Macs.Calendar.calendar_data(%{}, nil)
      # Logger.warn(day_blocks)

      # calendar_cs = Macs.Calendar.Calendar.changeset(%Macs.Calendar.Calendar{}, %{created_by_user_id: user.id})
      # res = Macs.Repo.insert(calendar_cs)

      # calendar = Macs.Repo.one(Macs.Calendar.Calendar)

      # Logger.warn("Calendars #{inspect(calendar)}")

      # event_cs = Macs.Calendar.Event.create_event_changeset(%Macs.Calendar.Event{}, %{created_by_user_id: user.id,
      #                                                                                 title: "My first event",
      #                                                                                 event_date: %{year: "2032",
      #                                                                                               month: "1",
      #                                                                                               day: "22",
      #                                                                                               hour: "0",
      #                                                                                               minute: "0"
      #                                                                                 },
      #                                                                                 start_time: %{hour: "20",
      #                                                                                               minute: "30"
      #                                                                                 }
      #                                                                                })

      # Logger.warn("event_cs #{inspect(event_cs)}")

      # #res = Macs.Repo.insert(event_cs)

      # res = Ecto.Multi.new()
      # |> Ecto.Multi.insert(:event, event_cs)
      # |> Ecto.Multi.insert(:calendar_event, fn %{event: event} ->
      #   Macs.Calendar.CalendarEvent.changeset(%Macs.Calendar.CalendarEvent{}, %{event_id: event.id,
      #                                                                           calendar_id: calendar.id
      #                                                                          })
      # end)
      # |> Ecto.Multi.insert(:user_calendar_event, fn %{event: event} ->
      #   Macs.Calendar.CalendarEvent.changeset(%Macs.Calendar.CalendarEvent{}, %{event_id: event.id,
      #                                                                           user_id: user.id
      #                                                                          })
      #   end)
      # |> Macs.Repo.transaction

      # Logger.warn("event insert: #{inspect(res)}")

      # {:ok, %{event: event}} = res
      
      # calendar2_cs = Macs.Calendar.Calendar.changeset(%Macs.Calendar.Calendar{}, %{created_by_user_id: user.id})
      # {:ok, calendar2} = Macs.Repo.insert(calendar2_cs)

      # res2 = Macs.Calendar.CalendarEvent.changeset(%Macs.Calendar.CalendarEvent{},
      #   %{event_id: event.id,
      #     calendar_id: calendar2.id,
      #     ref_type: "ROOT"
      #   })
      # |> Macs.Repo.insert()

      # Logger.warn(inspect(res2))

      # events = Macs.Repo.all(Macs.Calendar.Event) |> Macs.Repo.preload(:calendars)

      # Logger.warn("events #{inspect(events)}")

      # import Ecto.Query
      # items = from(e in Macs.Calendar.Event)
      # |> join(:left, [e], ce in Macs.Calendar.CalendarEvent, on: e.id == ce.event_id)
      # |> join(:left, [e, ce], c in Macs.Calendar.Calendar, on: ce.calendar_id == c.id)
      # |> join(:left, [e, ce, c], u in Macs.Accounts.User, on: ce.user_id == u.id)
      # |> select([e, ce, c, u], {e.id, e.title, ce.ref_type, c.id, u.username})
      # |> Macs.Repo.all()
      # Logger.warn("Items #{inspect(items)}")


      # event1 = Macs.Repo.one(Macs.Calendar.Event)
      # |> Macs.Repo.preload([:calendars])

      # Logger.warn("event1 #{inspect(event1)}")

      # calendar1_events = Macs.Repo.get(Macs.Calendar.Calendar, calendar.id)
      # |> Macs.Repo.preload([:events])
      
      # Logger.warn("calendar_1_events #{inspect(calendar1_events)}")

      # user = Macs.Repo.get(Macs.Accounts.User, user.id)
      # |> Macs.Repo.preload([:events])
      
      # Logger.warn("user #{inspect(user)}")

      # events = Macs.Repo.all(Macs.Calendar.Event)
      # |> Macs.Repo.preload([:calendars, :user_calendars])

      # for event <- events do
      #   Logger.warn("#{event.id} CALS: #{inspect(Enum.map(event.calendars, fn c -> Integer.to_string(c.id) end))} USERS: #{inspect(Enum.map(event.user_calendars, fn u -> u.username end))}")

      # end

      # IO.puts("hello world")

      # current_start_date_str = "2023-01-16"
      
      # cal_events = Macs.Calendar.events_for_frontpage(current_start_date_str, nil)

      # IO.puts("cal_events#{length(cal_events)}")

      IO.puts("Hello world")

      ms = [%{name: "alice", age: 27},
            %{name: "bob", age: 23}]

      IO.puts("ms #{inspect(ms)}")

      all = fn :get_and_update, data, next ->

        data
        |> Enum.map(next)
        |> IO.inspect()
        |> Enum.unzip()
        |> IO.inspect()

      end
      
      res = get_and_update_in(ms, [all, :age], fn age -> {age, age + 100} end)

      IO.puts("res #{inspect(res)}")
      
      a = [1, 2, nil, 3]

      res = for x <- a, x, do: x

      res = for {op, n} = op_n <- [{:dec_event_count_column_id, -1}, {:inc_event_count_column_id, 1}], op, do: op_n
      
      IO.puts("res #{inspect(res)}")

    end
  end
end
