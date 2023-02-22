defmodule MacsWeb.AdminController do
  use MacsWeb, :controller

  alias Macs.Util.Report

  alias Macs.Repo

  alias Macs.Postings

  import Ecto.Query

  plug :get_report when action in [:mark_handled, :mark_unhandled,
                                   :delete_post_mark_handled, :undelete_post,
                                   :block_user_mark_handled, :unblock_user,
                                   :hide_event_mark_handled, :unhide_event]

  # Might be useful in dev:
  # <%= if function_exported?(Routes, :live_dashboard_path, 2) do %>
  #   <li><%= link "LiveDashboard", to: Routes.live_dashboard_path(@conn, :home) %></li>
  # <% end %>


  
  def show(conn, _params) do
    reports_unhandled_count = Macs.Util.Report
    |> where([r], is_nil(r.handled_user_id))
    |> select([r], %{count: count(r.id)})
    |> Macs.Repo.one
    |> Map.get(:count)

    user_counts = Macs.Accounts.User
    |> select([u], %{all: count(u.id), confirmed: count(u.confirmed_at)})
    |> Macs.Repo.one

    last_registered_usernames = Macs.Accounts.User
    |> order_by([u], desc: u.id)
    |> limit(5)
    |> select([u], u.username)
    |> Macs.Repo.all

    
    event_count = Macs.Calendar.Event
    |> select([e], count(e.id))
    |> Macs.Repo.one

    last_added_events = Macs.Calendar.Event
    |> order_by([e], desc: e.id)
    |> limit(5)
    |> join(:left,[e], u in assoc(e, :created_by_user))
    |> select([e, cbu], map(e, [:title, :slug, :event_date, :start_time]))
    |> select_merge([e, cbu], %{created_by_user_username: cbu.username})
    |> Macs.Repo.all
    
    tags_count = Macs.Taggable.Tagging
    |> join(:right, [tg], t in assoc(tg, :tag))
    |> group_by([tg, t], t.name)
    |> select([tg, t], {t.name, count(t.id)})
    |> Macs.Repo.all

    last_forum_post = Macs.Forum.Topic
    |> join(:inner, [t], lp in assoc(t, :last_post))
    |> join(:left, [t, lp], u in assoc(lp, :user))
    |> order_by([t, lp, u], [desc: lp.inserted_at])
    |> limit(1)
    |> select([t, lp, u], %{topic_id: t.id, topic_title: t.title, post_id: lp.id, post_text: lp.text, post_username: u.username, at_timestamp: lp.inserted_at})
    |> Macs.Repo.one

    calendar_user_id = Macs.Repo.one(Macs.Accounts.User |> where([u], u.username == "calendar") |> select([u], u.id))

    duplicate_events = Macs.Calendar.Event
    |> join(:left,[ce], u in assoc(ce, :created_by_user))
    |> where([ce], is_nil(ce.deleted_at)) # todo could also skip hidden events?
    |> group_by([ce, cbu], [:event_date, :start_time])
    |> select([ce, cbu], {ce.event_date, ce.start_time, fragment("json_agg(array_to_json(?::varchar[]))", [ce.id, ce.title, ce.slug, cbu.username])})
    |> having([ce, cbu], count(ce.id) >= 2 and fragment("? = ANY(array_agg(?))", ^calendar_user_id, ce.created_by_user_id))
    |> Macs.Repo.all

    conn
    |> render("show.html",
    conn: conn,
    reports_unhandled_count: reports_unhandled_count,
    user_counts: user_counts,
    last_registered_usernames: last_registered_usernames,
    last_forum_post: last_forum_post,
    event_count: event_count,
    last_added_events: last_added_events,
    duplicate_events: duplicate_events,
    tags: tags_count,
    tags_filter: []
    )
  end

  def show_reports(conn, params) do
    user_query = (from u in Macs.Accounts.User, select: [:username, :is_blocked, :deleted_at])

    reports_query = (from r in Macs.Util.Report, order_by: [desc: :id], preload: [post: [post_tree: [:topic], user: ^user_query],
                                                                                  topic: [created_by_user: ^user_query],
                                                                                  event: [created_by_user: ^user_query],
                                                                                  user: ^user_query,
                                                                                  reporting_user: ^user_query])

    reports_query = case params do
                      %{"unhandled" => _unhandled} -> where(reports_query, [r], is_nil(r.handled_user_id))
                      _ -> reports_query
                    end

    opts = []
    params = params
    |> Map.take(["per_page", "page"])

    {reports, pagination} = Repo.paginate(reports_query, params, opts)
    reports = Enum.map(reports, fn report ->
      case report do
        %{post: post} -> Map.put(report, :post, Macs.Postings.Post.render_text_to_markdown(post))
        _ -> report
      end
    end)

    
    render(conn, "reports.html", conn: conn, reports: reports, pagination: pagination)
  end

  defp get_report(conn, _opts) do
    %{"report_id" => report_id} = conn.params
    report = Repo.get!(Report, report_id)

    assign(conn, :report, report)
  end

  def mark_handled(conn, %{"report_id" => _report_id}) do
    report = conn.assigns.report

    %{id: current_user_id} = conn.assigns.current_user

    changeset = Ecto.Changeset.change(report, %{handled_user_id: current_user_id})
    {:ok, _report} = Repo.update(changeset)

    #text(conn, "Hello report #{inspect(report)} and params: #{inspect(params)}")
    conn
    |> put_flash(:info, "Report marked as handled")
    |> redirect(to: Routes.admin_path(conn, :show_reports, conn.query_params))
  end

  def mark_unhandled(conn, %{"report_id" => _report_id}) do
    report = conn.assigns.report

    changeset = Ecto.Changeset.change(report, %{handled_user_id: nil})
    {:ok, _report} = Repo.update(changeset)

    conn
    |> put_flash(:info, "Report unmarked as handled")
    |> redirect(to: Routes.admin_path(conn, :show_reports, conn.query_params))
  end


  def delete_post_mark_handled(conn, %{"report_id" => _report_id} = params) do
    report = conn.assigns.report
    post = Repo.get!(Macs.Forum.Post, report.post_id)

    {:ok, _post} = Postings.delete_post(post)

    conn = put_flash(conn, :info, "Deleted post #{post.id}")
    mark_handled(conn, params)
  end

  def undelete_post(conn, %{"report_id" => _report_id}) do
    report = conn.assigns.report
    post = Repo.get!(Macs.Forum.Post, report.post_id)

    {:ok, _post} = Postings.undelete_post(post)

    conn
    |> put_flash(:info, "UnDeleted post #{post.id}")
    |> redirect(to: Routes.admin_path(conn, :show_reports, conn.query_params))
  end

  def block_user_mark_handled(conn, %{"report_id" => _report_id} = params) do
    report = conn.assigns.report
    user = Repo.get!(Macs.Accounts.User, report.user_id)

    {:ok, _user} = Macs.Accounts.block_user(user)

    mark_handled(conn, params)
  end

  def unblock_user(conn, %{"report_id" => _report_id}) do
    report = conn.assigns.report
    user = Repo.get!(Macs.Accounts.User, report.user_id)

    {:ok, _user} = Macs.Accounts.unblock_user(user)

    conn
    |> put_flash(:info, "UnBlocked user #{user.username} #{user.id}")
    |> redirect(to: Routes.admin_path(conn, :show_reports, conn.query_params))
  end


  def hide_event_mark_handled(conn, %{"report_id" => _report_id} = params) do
    report = conn.assigns.report
    event = Repo.get!(Macs.Calendar.Event, report.event_id)

    changeset = Ecto.Changeset.change(event, %{hidden: true})
    {:ok, _event} = Repo.update(changeset)

    mark_handled(conn, params)
  end

  def unhide_event(conn, %{"report_id" => _report_id}) do
    report = conn.assigns.report

    event = Repo.get!(Macs.Calendar.Event, report.event_id)

    changeset = Ecto.Changeset.change(event, %{hidden: nil})
    {:ok, _event} = Repo.update(changeset)

    conn
    |> put_flash(:info, "UnHide event #{event.title} #{event.slug}")
    |> redirect(to: Routes.admin_path(conn, :show_reports, conn.query_params))
  end


  def rename_tag(conn, %{"tags" => %{"tag_now" => tag_now, "tag_after" => tag_after}}) do

    existing_tag = Macs.Repo.one(Macs.Taggable.Tag |> where([t], t.name == ^tag_now))

    if !existing_tag do
      conn
      |> put_flash(:error, "There is no existing tag #{ tag_now }")
      |> redirect(to: Routes.admin_path(conn, :show))
    else
      tag_cs = Macs.Taggable.Tag.admin_rename_tag_changeset(existing_tag, %{name: tag_after})
      case Macs.Repo.update(tag_cs) do
        {:ok, tag} ->
          conn
          |> put_flash(:info, "Renamed tag from #{ tag_now } to #{ tag_after }")
          |> redirect(to: Routes.admin_path(conn, :show))
        {:error, changeset} ->

          {:name, {name_error_str, name_error_why}} = List.keyfind(changeset.errors, :name, 0)

          conn
          |> put_flash(:error, "Could not rename tag from #{ tag_now } to #{ tag_after }")
          |> put_flash(:error, "Tag name error: #{ name_error_str }")
          |> redirect(to: Routes.admin_path(conn, :show))
      end
    end
  end

  def newsletter_subscriber_count(conn, params) do
    MacsWeb.NewsletterController.get_newsletter_subscriber_count(conn, params)
  end

  def flyer(conn, _params) do
    conn
    |> put_layout(false)
    |> put_root_layout(false)
    |> render("flyer.html")
  end
end
