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
    end
  end
end
