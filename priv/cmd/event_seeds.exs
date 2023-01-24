# run with mix run priv/cmd/event_seeds.ex

make_user = fn username ->
  if user = Macs.Accounts.get_user_by_username(username) do
    user
  else
    password = username <> username
    email = "#{username}@demo.macs.exmple"

    {:ok, user} = Macs.Accounts.register_user(%{username: username,
                                                password: password,
                                                email: email})
    user
  end
end

alice = make_user.("alice123")
bob = make_user.("bobishere")
dog = make_user.("thetheaterdog")
cat = make_user.("catsforpresident")

users = [alice, bob, dog, cat]

usernames_str = Enum.join(Enum.map(users, fn user -> user.username end), ",")
IO.puts("The usernames: #{usernames_str}")

dict_file = "/usr/share/dict/american-english"


{:ok, counter_pid} = Agent.start_link(fn -> 0  end)

counter_inc = fn -> Agent.get_and_update(counter_pid, fn i -> {i, i + 1} end) end
counter_get = fn -> Agent.get(counter_pid, fn i -> i end) end

{:ok, words_pid} = Agent.start_link(fn -> {}  end)
words_add = fn (word) -> Agent.update(words_pid, fn w -> Tuple.append(w, String.trim(word)) end) end
words_get = fn -> Agent.get(words_pid, fn w -> w end) end


File.open(dict_file, [:read], fn file ->
  IO.stream(file, :line)
  |> Enum.take_every(100)
  |> Enum.take(300)
  |> Enum.map(fn word ->
    counter_inc.()
    words_add.(word)
  end)
end)

words = words_get.()

make_sentence = fn (num_words) ->
    num_words = if num_words > 12 do
      num_words + 20 # make some sentences extra long
    else
      num_words
    end
    Range.new(0, num_words)
    |> Enum.map(fn _i -> elem(words, :rand.uniform(tuple_size(words) - 1)) end)
    |> Enum.join(" ")
end




events_res = Enum.map(1..10, fn i ->
    random_user = Enum.random(users)

    title_length = 4 + (floor(:rand.uniform( 8 )))
    event_title = make_sentence.(title_length)

    event_month = Enum.random(["01", "02", "03", "04"])
    event_day = Enum.random(1..28)
    |> then(fn d -> "#{d}" end)
    |> String.pad_leading(2, "0")

    event_date = "2023-#{event_month}-#{event_day}"

    start_time_hour = Enum.random(15..23)
    |> then(fn d -> "#{d}" end)
    |> String.pad_leading(2, "0")

    start_time_minute = Enum.random(["00", "05", "10", "15", "20", "25", "30", "35", "40", "45", "50", "55"])

    start_time = "#{start_time_hour}:#{start_time_minute}"

    body_length = 9 + floor(:rand.uniform(20))
    event_body = make_sentence.(body_length)

    event_params = %{"created_by_user_id" => random_user.id,
                     "title" => event_title,
                     "event_date" => event_date,
                     "start_time" => start_time,
                     "body" => event_body,
                     "post_on_frontpage_calendar" => "true"}

    event_params = if :rand.uniform() > 0.3 do
      Map.merge(event_params, %{"button_link" => "http:/localhost:4000/some_page", "button_text" => Enum.random(["Website", "Tickets"])})
    else
      event_params
    end
    
    event1_res = Macs.Calendar.create_event(event_params)

    IO.puts("event1_res #{inspect(event1_res)}")
    event1_res
end)

create_results = Enum.frequencies_by(events_res, fn {ok_or_error, _} -> ok_or_error end)

IO.puts("event create results #{inspect(create_results)}")

