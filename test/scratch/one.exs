defmodule Scratch.One do
  use Macs.DataCase

  alias Macs.Forum

  alias Macs.Forum.Topic

  #import Macs.ForumFixtures

  
  describe "topics" do
    test "First test" do

      require Logger
      
      user = Macs.AccountsFixtures.user_fixture()

      category = Macs.ForumFixtures.topic_category_fixture()

      post_text = "Some post text"
      
      attrs = %{"title" => "Some topic title",
                "post" => post_text,
                "created_by_user" => user,
                "topic_category_id" => category.id}
      cs = Topic.create_topic_changeset(%Topic{}, attrs)
      # Logger.warn("cs: #{inspect(cs)}")
      assert cs.valid?
      assert {:ok, topic} = Forum.create_topic(attrs)

      # Logger.warn("topic: #{inspect(topic)}")
      posts = Repo.all(Macs.Forum.Post)
      posts = Repo.preload(posts, [:user, topic: :topic_category])
      post = hd posts
      # Logger.warn("posts: #{inspect(posts)}")
      assert post.text == post_text
      assert post.topic_id == topic.id
      assert post.user_id == topic.created_by_user_id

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

      Logger.warn("Hello!")
      
      day_blocks = Macs.Calendar.calendar_data(%{}, nil)
      Logger.warn(day_blocks)
    end
  end
end
