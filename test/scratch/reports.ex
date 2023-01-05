defmodule Scratch.Reports do
  use Macs.DataCase

  alias Macs.Forum

  alias Macs.Forum.{Topic, Post}

  alias Macs.Accounts.User

  alias Macs.Util.Report

  describe "topics" do
    test "First test" do

      require Logger
      Logger.warn("Hello Reports test scratch")

      user = Macs.AccountsFixtures.user_fixture()

      topic_category = Macs.ForumFixtures.topic_category_fixture()

      topic = Macs.ForumFixtures.topic_fixture(%{"post" => "Opening post",
                                                 "created_by_user" => user,
                                                 "topic_category_id" => topic_category.id})

      post = Macs.ForumFixtures.post_fixture(%{"user" => user,
                                               "topic_id" => topic.id})



      Logger.warn("user: #{inspect(user)}")
      Logger.warn("post: #{inspect(post)}")
      Logger.warn("topic: #{inspect(topic)}")

      posts = Repo.all(from p in Post)

      Logger.warn("posts length: #{length(posts)}")
      for post <- posts do
        Logger.warn("post: #{inspect(post)}")
      end

      topics = Repo.all(Topic)

      Logger.warn("topics length: #{length(topics)}")
      for topic <- topics do
        Logger.warn("topic: #{inspect(topic)}")
      end

      report_attrs = %{reporting_user_id: user.id,
                       post_id: post.id
                      }

      for post <- posts do
        report_attrs = %{reporting_user_id: user.id,
                         post_id: post.id
                        }
        {:ok, _report} = %Report{}
        |> Report.changeset(report_attrs)
        |> Repo.insert()
      end

      for topic <- topics do
        report_attrs = %{reporting_user_id: user.id,
                         topic_id: topic.id
                        }
        {:ok, _report} = %Report{}
        |> Report.changeset(report_attrs)
        |> Repo.insert()
      end

      reports = Repo.all(Report)
      |> Repo.preload([:post, :topic])
      Logger.warn("report count: #{length(reports)}")
      for report <- reports do
        Logger.warn("report: #{inspect(report)}")
      end

      # TODO check with join instead of preload

      # Logger.warn("____")
      # Logger.warn("____")
      # Logger.warn("____")

      # TODO this doesn't work yet
      # reports = Repo.all(from r in Report, join: p in Post, on: p.id == r.post_id)

      # Logger.warn("report count: #{length(reports)}")
      # for report <- reports do
      #   Logger.warn("report: #{inspect(report)}")
      # end

      # Logger.warn("Check check mic check")
      # usernames = (from u in Macs.Accounts.User, where: fragment("starts_with(username, ?)", "AAus"), limit: 2, select: [:username])
      # |> Repo.all()
      # |> Enum.map(fn user -> Map.take(user, [:username]) end)
      
      # for username <- usernames do
      #   Logger.warn("username; #{inspect(username)}")
      # end
    end
  end
end
