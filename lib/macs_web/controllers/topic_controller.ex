defmodule MacsWeb.TopicController do
  use MacsWeb, :controller

  alias Macs.Forum
  alias Macs.Forum.Topic

  def index(conn, _params) do
    topics = Forum.list_topics()
    render(conn, "index.html", topics: topics)
  end


  def show_redirect_slug(conn, %{"topic_id" => topic_id}) do
    topic = Forum.get_topic!(topic_id)
    redirect(conn, to: Routes.topic_path(conn, :show, topic_id, topic.slug))
  end

  
  def show(conn, %{"topic_id" => topic_id, "topic_slug" => topic_slug}) do
    topic = Forum.get_topic!(topic_id)
    render(conn, "show.html", topic: topic)
  end

  def edit(conn, %{"id" => id}) do
    topic = Forum.get_topic!(id)
    changeset = Forum.change_topic(topic)
    render(conn, "edit.html", topic: topic, changeset: changeset)
  end

  def update(conn, %{"id" => id, "topic" => topic_params}) do
    topic = Forum.get_topic!(id)

    case Forum.update_topic(topic, topic_params) do
      {:ok, topic} ->
        conn
        |> put_flash(:info, "Topic updated successfully.")
        |> redirect(to: Routes.topic_path(conn, :show, topic))

      {:error, %Ecto.Changeset{} = changeset} ->
        render(conn, "edit.html", topic: topic, changeset: changeset)
    end
  end

  def delete(conn, %{"id" => id}) do
    topic = Forum.get_topic!(id)
    {:ok, _topic} = Forum.delete_topic(topic)

    conn
    |> put_flash(:info, "Topic deleted successfully.")
    |> redirect(to: Routes.topic_path(conn, :index))
  end
end
