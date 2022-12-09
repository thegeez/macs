defmodule Macs.ForumTest do
  use Macs.DataCase

  alias Macs.Forum

  describe "topics" do
    alias Macs.Forum.Topic

    import Macs.ForumFixtures

    @invalid_attrs %{description: nil, locked: nil, post_count: nil, root_post_count: nil, sticky: nil, title: nil, view_count: nil}

    test "list_topics/0 returns all topics" do
      topic = topic_fixture()
      assert Forum.list_topics() == [topic]
    end

    test "get_topic!/1 returns the topic with given id" do
      topic = topic_fixture()
      assert Forum.get_topic!(topic.id) == topic
    end

    test "create_topic/1 with valid data creates a topic" do
      valid_attrs = %{description: "some description", locked: true, post_count: 42, root_post_count: 42, sticky: true, title: "some title for create topic", view_count: 42}

      assert {:ok, %Topic{} = topic} = Forum.create_topic(valid_attrs)
      assert topic.description == "some description"
      assert topic.locked == true
      assert topic.post_count == 42
      assert topic.root_post_count == 42
      assert topic.sticky == true
      assert topic.title == "some title for create topic"
      assert topic.slug == "some_title_for_create_topic"
      assert topic.view_count == 42
    end

    test "create_topic/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Forum.create_topic(@invalid_attrs)
    end

    test "update_topic/2 with valid data updates the topic" do
      topic = topic_fixture()
      update_attrs = %{description: "some updated description", locked: false, post_count: 43, root_post_count: 43, slug: "some updated slug", sticky: false, title: "some updated title", view_count: 43}

      assert {:ok, %Topic{} = topic} = Forum.update_topic(topic, update_attrs)
      assert topic.description == "some updated description"
      assert topic.locked == false
      assert topic.post_count == 43
      assert topic.root_post_count == 43
      assert topic.slug == "some updated slug"
      assert topic.sticky == false
      assert topic.title == "some updated title"
      assert topic.view_count == 43
    end

    test "update_topic/2 with invalid data returns error changeset" do
      topic = topic_fixture()
      assert {:error, %Ecto.Changeset{}} = Forum.update_topic(topic, @invalid_attrs)
      assert topic == Forum.get_topic!(topic.id)
    end

    test "delete_topic/1 deletes the topic" do
      topic = topic_fixture()
      assert {:ok, %Topic{}} = Forum.delete_topic(topic)
      assert_raise Ecto.NoResultsError, fn -> Forum.get_topic!(topic.id) end
    end

    test "change_topic/1 returns a topic changeset" do
      topic = topic_fixture()
      assert %Ecto.Changeset{} = Forum.change_topic(topic)
    end
  end

  describe "topic_categories" do
    alias Macs.Forum.TopicCategory

    import Macs.ForumFixtures

    @invalid_attrs %{description: nil, position: nil, slug: nil, title: nil, topic_count: nil, view_count: nil}

    test "list_topic_categories/0 returns all topic_categories" do
      topic_category = topic_category_fixture()
      assert Forum.list_topic_categories() == [topic_category]
    end

    test "get_topic_category!/1 returns the topic_category with given id" do
      topic_category = topic_category_fixture()
      assert Forum.get_topic_category!(topic_category.id) == topic_category
    end

    test "create_topic_category/1 with valid data creates a topic_category" do
      valid_attrs = %{description: "some description", position: 42, title: "some title", topic_count: 42, view_count: 42}

      assert {:ok, %TopicCategory{} = topic_category} = Forum.create_topic_category(valid_attrs)
      assert topic_category.description == "some description"
      assert topic_category.position == 42
      assert topic_category.slug == "some_title"
      assert topic_category.title == "some title"
      assert topic_category.topic_count == 42
      assert topic_category.view_count == 42
    end

    test "create_topic_category/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Forum.create_topic_category(@invalid_attrs)
    end

    test "update_topic_category/2 with valid data updates the topic_category" do
      topic_category = topic_category_fixture()
      update_attrs = %{description: "some updated description", position: 43, title: "some updated! title@(12/5/22)", topic_count: 43, view_count: 43}

      assert {:ok, %TopicCategory{} = topic_category} = Forum.update_topic_category(topic_category, update_attrs)
      assert topic_category.description == "some updated description"
      assert topic_category.position == 43
      assert topic_category.slug == "some_updated_title12522"
      assert topic_category.title == "some updated! title@(12/5/22)"
      assert topic_category.topic_count == 43
      assert topic_category.view_count == 43
    end

    test "update_topic_category/2 with invalid data returns error changeset" do
      topic_category = topic_category_fixture()
      assert {:error, %Ecto.Changeset{}} = Forum.update_topic_category(topic_category, @invalid_attrs)
      assert topic_category == Forum.get_topic_category!(topic_category.id)
    end

    test "delete_topic_category/1 deletes the topic_category" do
      topic_category = topic_category_fixture()
      assert {:ok, %TopicCategory{}} = Forum.delete_topic_category(topic_category)
      assert_raise Ecto.NoResultsError, fn -> Forum.get_topic_category!(topic_category.id) end
    end

    test "change_topic_category/1 returns a topic_category changeset" do
      topic_category = topic_category_fixture()
      assert %Ecto.Changeset{} = Forum.change_topic_category(topic_category)
    end
  end

  describe "posts" do
    alias Macs.Forum.Post

    import Macs.ForumFixtures

    @invalid_attrs %{text: nil}

    test "list_posts/0 returns all posts" do
      post = post_fixture()
      assert Forum.list_posts() == [post]
    end

    test "get_post!/1 returns the post with given id" do
      post = post_fixture()
      assert Forum.get_post!(post.id) == post
    end

    test "create_post/1 with valid data creates a post" do
      valid_attrs = %{text: "some text"}

      assert {:ok, %Post{} = post} = Forum.create_post(valid_attrs)
      assert post.text == "some text"
    end

    test "create_post/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Forum.create_post(@invalid_attrs)
    end

    test "update_post/2 with valid data updates the post" do
      post = post_fixture()
      update_attrs = %{text: "some updated text"}

      assert {:ok, %Post{} = post} = Forum.update_post(post, update_attrs)
      assert post.text == "some updated text"
    end

    test "update_post/2 with invalid data returns error changeset" do
      post = post_fixture()
      assert {:error, %Ecto.Changeset{}} = Forum.update_post(post, @invalid_attrs)
      assert post == Forum.get_post!(post.id)
    end

    test "delete_post/1 deletes the post" do
      post = post_fixture()
      assert {:ok, %Post{}} = Forum.delete_post(post)
      assert_raise Ecto.NoResultsError, fn -> Forum.get_post!(post.id) end
    end

    test "change_post/1 returns a post changeset" do
      post = post_fixture()
      assert %Ecto.Changeset{} = Forum.change_post(post)
    end
  end
end
