# run with
# mix run priv/cmd/forum_seeds.exs

# h/t to lapis community seeds

IO.puts("Hello world!")

dict_file = "/usr/share/dict/american-english"


{:ok, counter_pid} = Agent.start_link(fn -> 0  end)

counter_inc = fn -> Agent.get_and_update(counter_pid, fn i -> {i, i + 1} end) end
counter_get = fn -> Agent.get(counter_pid, fn i -> i end) end

{:ok, words_pid} = Agent.start_link(fn -> {}  end)
words_add = fn (word) -> Agent.update(words_pid, fn w -> Tuple.append(w, String.trim(word)) end) end
words_get = fn -> Agent.get(words_pid, fn w -> w end) end


File.open(dict_file, [:read], fn file ->
  IO.stream(file, :line)
  |> Enum.drop(500)
  |> Enum.take(100)
  |> Enum.map(fn word ->
    counter_inc.()
    words_add.(word)
  end)
end)

words = words_get.()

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

IO.puts("The usernames:")
Macs.Repo.all(Macs.Accounts.User)
|> Enum.map(fn user -> user.username end)
|> Enum.join(",")
|> IO.puts()

IO.puts("line count #{counter_get.()}")
IO.puts("word count #{tuple_size(words)}")

defmodule FS do
 
  def make_sentence(words, num_words) do
    num_words = if num_words > 12 do
      num_words + 20 # make some sentences extra long
    else
      num_words
    end
    Range.new(0, num_words)
    |> Enum.map(fn _i -> elem(words, :rand.uniform(tuple_size(words) - 1)) end)
    |> Enum.join(" ")
  end

  def add_posts(words, users, post_tree, parent_post \\ nil, post_depth \\ 0) do
    base_count = if parent_post do
      5
    else
      22
    end

    num_posts = if post_depth == 0 do
      base_count
    else
      trunc(base_count * :rand.uniform())
    end

    for i <- 0..num_posts do
      poster = Enum.random(users)

      IO.puts("poster: #{inspect(poster)}")
      
      post = if post_depth == 0 do
        {:ok, post, _page_params} = Macs.Postings.create_root_post(
          %{"post_tree_id" => post_tree.id,
            "text" => make_sentence(words, 7 + :rand.uniform(6)),
            "user" => poster
          }, post_tree)
        post
      else
        {:ok, post} = Macs.Postings.create_reply(
          %{"post_tree_id" => post_tree.id,
            "text" => make_sentence(words, 7 + :rand.uniform(6)),
            "parent_post_id" => parent_post && parent_post.id,
            "user" => poster
          }
        )
        post
      end

      post_depth = post_depth + 1

      if post_depth < 5 do
        k = :rand.uniform()
        if k > ( 0.2 * abs(post_depth - 4)) do
          add_posts(words, users, post_tree, post, post_depth)
        end
      end
    end

  end
end

# http://localhost:4000/forum/topics/10/the_sixth_topic
# topic_id = 36 # 10
# topic = Macs.Forum.get_topic_for_show!(topic_id)
# post_tree = topic.post_tree
# calender_event = Macs.Repo.get(Macs.Calendar.CalendarEvent, 155)
# |> Macs.Repo.preload([:post_tree])
# post_tree = calender_event.post_tree

# event = Macs.Repo.get(Macs.Calendar.Event, 63)
# |> Macs.Repo.preload([:post_tree])
# post_tree = event.post_tree

post_tree = Macs.Repo.get(Macs.Postings.PostTree, 110)

FS.add_posts(words, users, post_tree)

# 25 post_tree
# Macs.Repo.one(
