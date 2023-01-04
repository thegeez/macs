defmodule Macs.ForumFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Macs.Forum` context.
  """

  @doc """
  Generate a topic.
  """
  def topic_fixture(attrs \\ %{}) do
    {:ok, topic} =
      attrs
      |> Enum.into(%{
        "description" => "some description",
        "locked" => true,
        "post_count" => 42,
        "root_post_count" => 42,
        "sticky" => true,
        "title" => "some title",
        "view_count" => 42
      })
      |> Macs.Forum.create_topic()

    topic
  end

  @doc """
  Generate a topic_category.
  """
  def topic_category_fixture(attrs \\ %{}) do
    {:ok, topic_category} =
      attrs
      |> Enum.into(%{
        description: "some description",
        position: 42,
        title: "some title",
        topic_count: 42,
        view_count: 42
      })
      |> Macs.Forum.create_topic_category()

    topic_category
  end

  @doc """
  Generate a post.
  """
  def post_fixture(attrs \\ %{}) do
    {:ok, post} =
      attrs
      |> Enum.into(%{
        "text" => "some text"
      })
      |> Macs.Forum.create_post()

    post
  end
end
