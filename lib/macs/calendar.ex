defmodule Macs.Calendar do
  @moduledoc """
  The Calendar
  """

  import Ecto.Query, warn: false
  alias Macs.Repo

  alias Macs.Calendar.CalendarEvent
  alias Macs.Calendar.Event
  
  alias Macs.Postings.PostTree

  @frontpage_calendar_id 1

  @default_tz "Europe/Paris" # TODO from param/connection
  
  def calendar_data(event_links, start_date_string) do
    # event_links {"09-10": "E20220910 anchor"} from event month-day to event key for anchor links
    
    start_time = case start_date_string && Timex.parse(start_date_string, "{YYYY}-{0M}-{D}") do
                   {:ok, result} -> result
                   _ -> Timex.now(@default_tz)
                 end

    start_date = Timex.to_date(start_time)

    month = start_date.month # 1 - 12
    month_day = start_date.day # 1 - 31
    week_day = Timex.weekday(start_time, :sunday) # 1 = Sunday, 7 = Saturday
    year = start_date.year

    date_str_maker = fn date_t ->
      Enum.join([date_t.year,
                 String.pad_leading("#{date_t.month}", 2, "0"),
                 String.pad_leading("#{date_t.day}", 2, "0")],
        "-")
    end

    prev_start_date_str = date_str_maker.(Timex.shift(start_date, weeks: -4))

    next_start_date_str = date_str_maker.(Timex.shift(start_date, weeks: 4))

    today_time = Timex.now(@default_tz) |> Timex.to_date
    today_month = today_time.month
    today_day = today_time.day

    first_monday_n = month_day - (if week_day == 1 do 6 else week_day - 2 end)

    month = if first_monday_n < 1 do # calendar starts with the tail end of a month
      month - 1
    else
      month
    end
    {month, prev_year} = if month == 0 do # first month is last year
      {12, year - 1}
    else
      {month, year}
    end

    first_monday_n = if first_monday_n < 1 do
      first_monday_n + Timex.days_in_month(prev_year, month)
    else
      first_monday_n
    end

    month_color = rem(month, 2) == 0 # two color alternate true/false, keep it consistent when changing start date

    # TODO don't use this hack around lack of mutable vars :)
    vars = %{day_n: first_monday_n,
             month_n: month,
             year_n: year,
             month_end_n: Timex.days_in_month(year, month),
             month_color: month_color,
             prev_month_left: nil,
             prev_month_right: nil,
             day_blocks: []
            }

    day_blocks = Enum.reduce(1..6, vars, fn _row_n, vars ->
      vars = Map.put(vars, :row_blocks, [])
      vars = Enum.reduce(1..7, vars, fn col, vars ->
        # left column
        vars = if col == 1 do
          if vars.prev_month_left == vars.month_n do
            Map.put(vars, :row_blocks, [%{month_abbr: ""} | vars.row_blocks])
          else
            month_abbr = Timex.month_shortname(vars.month_n)
            vars
            |> Map.put(:prev_month_left, vars.month_n)
            |> Map.put(:row_blocks, [%{month_abbr: month_abbr} | vars.row_blocks])
          end
        else
          vars
        end

        # regular days
        event_link_key = Enum.join([String.pad_leading("#{vars.month_n}",2,"0"), String.pad_leading("#{vars.day_n}",2,"0")],"-")
        event_link = Map.get(event_links, event_link_key)
        day_block = %{day_n: vars.day_n,
                      month_n: vars.month_n,
                      month_color: vars.month_color,
                      weekend: (col == 6 || col == 7),
                      today: (vars.month_n == today_month && vars.day_n == today_day),
                      link: event_link}

        # inc day and inc month/year if needed
        vars = Map.put(vars, :day_n, vars.day_n + 1)
        vars = if vars.month_end_n < vars.day_n do
          vars = Map.put(vars,:day_n, 1)
          vars = if vars.month_n == 12 do
            vars
            |> Map.put(:month_n, 1)
            |> Map.put(:year_n, vars.year_n + 1)
          else
            Map.put(vars, :month_n, vars.month_n + 1)
          end
          vars
          |> Map.put(:month_color, not vars.month_color)
          |> Map.put(:month_end_n, Timex.days_in_month(vars.year_n, vars.month_n))
        else
          vars
        end

        row_blocks = [day_block | vars.row_blocks]
        vars = Map.put(vars, :row_blocks, row_blocks)

        # month abbr on right side
        vars = if col == 7 do
          if vars.prev_month_right == vars.month_n do
            Map.put(vars, :row_blocks, [%{month_abbr: ""} | vars.row_blocks])
          else
            month_abbr = Timex.month_shortname(vars.month_n)
            vars
            |> Map.put(:prev_month_right, vars.month_n)
            |> Map.put(:row_blocks, [%{month_abbr: month_abbr} | vars.row_blocks])
          end
        else
          vars
        end


        vars
      end)

      row_blocks = Map.get(vars, :row_blocks) |> Enum.reverse
      day_blocks = [row_blocks | vars.day_blocks]
      Map.put(vars, :day_blocks, day_blocks)
    end)
    |> Map.get(:day_blocks)
    |> Enum.reverse

    %{day_blocks: day_blocks,
      prev_start_date_str: prev_start_date_str,
      next_start_date_str: next_start_date_str
      }
  end

  def event_links(events) do
    # event.event_date
    # %{"MM-DD" => event.slug}
    Enum.reduce(events, %{}, fn event, acc ->
      event_date_key = String.pad_leading("#{event.event_date.month}", 2, "0") <> "-" <> String.pad_leading("#{event.event_date.day}", 2, "0")
      Map.put(acc, event_date_key, event_date_key)
    end)
  end


  def tags_filter_and_op(params) do
    # "<some other path>/t/all/<tag_1>/.../<tag_n>"
    tags_filter = Map.get(params,"tags_join",[])
    {tags_filter, tags_filter_op} = if first_tag = Enum.at(tags_filter,0) do
      if first_tag == "all" do
        {tl(tags_filter), :and}
      else
        {tags_filter, :any}
      end
    else
      {tags_filter, :any}
    end
    {tags_filter, tags_filter_op}
  end
  

  def create_event(event_params) do
    event_cs = Event.create_event_changeset(%Event{}, event_params)

    user_id = Ecto.Changeset.get_field(event_cs, :created_by_user_id)

    trans_op_res = Ecto.Multi.new()
    |> Ecto.Multi.insert(:event, event_cs)
    |> update_event_tags(event_params)
    |> Ecto.Multi.insert(:profile_event, fn %{event: event} ->
      Macs.Calendar.CalendarEvent.changeset(%Macs.Calendar.CalendarEvent{}, %{event_id: event.id,
                                                                              user_id: user_id,
                                                                              ref_type: CalendarEvent.ref_types.attend_none
                                                                             })
    end)
    |> Ecto.Multi.insert(:profile_event_post_tree_event, fn %{profile_event: profile_event} ->
      Ecto.Changeset.change(%PostTree{}, %{calendar_event_id: profile_event.id})
    end)
    |> Ecto.Multi.insert(:post_tree_event, fn %{event: event} ->
      Ecto.Changeset.change(%PostTree{}, %{event_id: event.id})
    end)
    |> insert_multi_post_on_frontpage(event_cs)
    |> Macs.Repo.transaction

    case trans_op_res do
      {:ok, %{event: event}} ->
        {:ok, event}
        |> after_event_change_actions

      {:error, :event, changeset, _all_changes} ->
        changeset = if changeset.errors[:slug] && !changeset.errors[:title] do
            Ecto.Changeset.add_error(changeset, :title, "title is too similar to an existing title")
          else
            changeset
          end
        {:error, changeset}
      {:error, :event_tags, changeset, _all_changes} ->
        {:error, changeset}
      {:error, _, _, _} ->
        raise "Error in CalendarEvent"
    end
  end

  def update_event(event, event_params) do
    event_cs = Event.create_event_changeset(event, event_params)

    trans_op_res = Ecto.Multi.new()
    |> Ecto.Multi.update(:event, event_cs)
    |> update_event_tags(event_params)
    |> then(fn multi ->
      if changed_slug = Ecto.Changeset.get_change(event_cs, :slug) do
        event_changed_cs = Ecto.Changeset.change(%Macs.Calendar.EventSlugChanged{slug_after: changed_slug, slug_before: event.slug})
        multi
        |> Ecto.Multi.insert(:event_slug_changed, event_changed_cs, on_conflict: :nothing)
      else
        multi
      end
    end)
    |> update_multi_post_on_frontpage(event_cs)
    |> Macs.Repo.transaction

    case trans_op_res do
      {:ok, %{event: event_after}} ->
        {:ok, event_after}
        |> after_event_change_actions

      {:error, :event, changeset, _all_changes} ->
        changeset = if changeset.errors[:slug] do
            Ecto.Changeset.add_error(changeset, :title, "title is too similar to an existing title")
          else
            changeset
          end
        {:error, changeset}
      {:error, :event_tags, changeset, _all_changes} ->
        {:error, changeset}
      {:error, _, _, _} -> raise "Error in CalendarEvent"
    end
  end

  def insert_multi_post_on_frontpage(multi, event_cs) do
    # returns what post_on_frontpage_calendar is set to
    post_on_frontpage_calendar = Ecto.Changeset.get_field(event_cs, :post_on_frontpage_calendar, false)

    if post_on_frontpage_calendar do # set to  true
      Ecto.Multi.insert(multi, :calendar_event, fn %{event: event} ->
        Macs.Calendar.CalendarEvent.changeset(%Macs.Calendar.CalendarEvent{}, %{event_id: event.id,
                                                                                calendar_id: @frontpage_calendar_id,
                                                                                ref_type: CalendarEvent.ref_types.root
                                                                               })
      end, on_conflict: :nothing)
    else # set to false
      multi
    end
  end

  def update_multi_post_on_frontpage(multi, event_cs) do
    # returns what post_on_frontpage_calendar CHANGED to, not what the current value is!
    post_on_frontpage_calendar = Ecto.Changeset.get_change(event_cs, :post_on_frontpage_calendar)

    if is_nil(post_on_frontpage_calendar) do
      multi # no change
    else
      event_id = Ecto.Changeset.get_field(event_cs, :id)

      if post_on_frontpage_calendar do # toggled to  true
        calendar_event_cs = CalendarEvent.changeset(%CalendarEvent{}, %{event_id: event_id,
                                                                        calendar_id: @frontpage_calendar_id
                                                                       })
        Ecto.Multi.insert(multi, :calendar_event, calendar_event_cs, on_conflict: :nothing)
      else # toggled to false
        # needs delete_all and query to delete as CalendarEvent has no primary key
        calendar_event_q = (from ce in CalendarEvent, where: ce.event_id == ^event_id and ce.calendar_id == ^@frontpage_calendar_id)
        Ecto.Multi.delete_all(multi, :calendar_event, calendar_event_q)
      end
    end
  end

  def update_event_tags(multi, event_params) do
    Ecto.Multi.run(multi, :event_tags, fn repo, %{event: event} ->

      tags_strs = event_params["tags_join"]
      |> String.split(",", trim: true)
      |> Enum.map(&String.trim/1)

      event = event
      |> repo.preload([:taggings])

      taggings_params = %{taggings: Enum.map(tags_strs, fn tag_name ->
                             %{event_id: event.id,
                               tag: %{name: tag_name}}
                           end)}


      event_cs = event
      |> Ecto.Changeset.cast(taggings_params, [])
      |> Ecto.Changeset.cast_assoc(:taggings, with: &Macs.Taggable.Tagging.update_event_tagging_changeset/2 ) # needs on_replace: :delete in event.ex to delete tags that are removed from event

      case repo.update(event_cs) do
        {:ok, event} ->
          {:ok, "tags added"}
        {:error, changeset} ->

          %{changes: %{taggings: tag_cs_errs}} = changeset

          tag_name_fails = for tag_cs <- tag_cs_errs, !tag_cs.valid? do
            %{changes: %{tag: %{changes: %{name: tag_name}}}} = tag_cs
            tag_name
          end

          changeset = Enum.reduce(tag_name_fails, changeset, fn tag_name, cs ->
            Ecto.Changeset.add_error(cs, :tags_join, "tag is not allowed: #{tag_name}")
          end)
          |> Ecto.Changeset.put_change(:tags_join, event_params["tags_join"])

          {:error, changeset}
      end
    end)
  end

  defp calendar_start_end_date(current_start_date_str) do
    current_start_date = if current_start_date_str do
      current_start_date_str_iso = "#{current_start_date_str}T00:00:00.000Z"

      {:ok, current_start_date} = NaiveDateTime.from_iso8601(current_start_date_str_iso)
      current_start_date
    else
      NaiveDateTime.utc_now()
    end
    monday_start = Timex.beginning_of_week(current_start_date, :mon)
    |> Timex.beginning_of_day

    end_date = Timex.shift(monday_start, weeks: 6) # the monday after the six weeks on the calendar

    # if today is in the first row of the calendar, we start at today instead of monday, so there are no event before today in the list. This makes the first event an upcoming event and not something earlier this week

    today_date = Timex.now(@default_tz) |> Timex.beginning_of_day
    
    start_date = if Timex.iso_week(today_date) == Timex.iso_week(monday_start) do
      # iso_week starts on monday, so same iso_week means today_date is in the first row
      today_date
    else
      monday_start
    end
    
    {start_date, end_date}
  end

  defp add_first_event_of_day(events) do
    # events are ordered by date & time already
    events
    |> Enum.chunk_by(fn event ->
      event.event_date
    end)
    |> Enum.flat_map(fn events_by_datetime ->
      [he | tles] = events_by_datetime
      anchor = Enum.map_join([he.event_date.month, he.event_date.day], "-", fn i -> String.pad_leading("#{i}", 2, "0") end)
      he = Map.put(he, :first_in_day_anchor, anchor)
      [he | tles]
    end)
  end

  def events_for_frontpage(current_start_date_str, maybe_user, tags_filter, tags_filter_op) do
    {start_date, end_date} = calendar_start_end_date(current_start_date_str)

    calendar_id = @frontpage_calendar_id
    events = from(c in Macs.Calendar.Calendar)
    |> where([c], c.id == ^calendar_id)
    |> join(:inner, [c], ce in Macs.Calendar.CalendarEvent, on: c.id == ce.calendar_id)
    |> join(:inner, [c, ce], e in Macs.Calendar.Event, on: ce.event_id == e.id)
    |> join(:inner, [c, ce, e], u in assoc(e, :created_by_user))
    |> where([c, ce, e, cbu], e.event_date >= ^start_date and e.event_date < ^end_date and fragment("? IS NOT TRUE", e.hidden) and is_nil(e.deleted_at))
    |> join(:inner, [c, ce, e, cbu], pt in Macs.Postings.PostTree, on: pt.event_id == e.id)
    |> order_by([c, ce, e, cbu, pt], [asc: e.event_date, asc: e.start_time])
    |> join(:left,[c, ce, e, cbu, pt], t in assoc(e, :tags))
    |> group_by([c, ce, e, cbu, pt, t], [c.id, ce.id, e.id, cbu.username, pt.id])
    |> select([c, ce, e, cbu, pt, t], {e, cbu.username, ce.ref_type, c.id, pt.id, fragment("string_agg(?,?)", t.name, ",")})
    |> then(fn q ->
      if length(tags_filter) > 0 do
        # arr1 @> arr2 is every item of arr2 in arr1?
        # arr1 && arr2 is any item of arr1 in arr2
        if tags_filter_op == :any do
          having(q, [c, ce, e, cbu, pt, t], fragment("array_agg(?) && ?::varchar[]", t.name, ^tags_filter))
        else
          # all
          having(q, [c, ce, e, cbu, pt, t], fragment("array_agg(?) @> ?::varchar[]", t.name, ^tags_filter))
        end
      else
        q
      end
    end)
    |> Macs.Repo.all()
    |> Enum.map(fn {ev, username, _ce_ref_type, cid, pt_id, tags_join} -> if ev do
      ev
      |> Map.put(:created_by_user, %{username: username})
      |> Map.put(:post_tree, %{id: pt_id})
      |> Map.put(:temp_calendar_id, cid)
      |> Map.put(:tags_join, tags_join)
      |> Macs.Calendar.Event.render_text_to_markdown
    end
    end)
    |> add_first_event_of_day
    
    # attach calendar events for current user
    events = if user = maybe_user do
      event_ids = Enum.map(events, fn e -> e.id end)
      calendar_events_by_event_id =
        Macs.Calendar.CalendarEvent
        |> where([ce], ce.user_id == ^user.id and ce.event_id in ^event_ids
      and ce.ref_type != ^CalendarEvent.ref_types.attend_none # user was attending, but switched back to none
      and ce.ref_type != ^CalendarEvent.ref_types.root # user created the event, but has not set attending
      )
      |> join(:left, [ce], pt in assoc(ce, :post_tree))
      |> select_merge([ce, pt], %{post_tree: pt})
      |> Macs.Repo.all()
      |> Enum.into(%{}, fn ce -> {ce.event_id, ce} end)
        events = Enum.map(events, fn e ->
          if ce = Map.get(calendar_events_by_event_id, e.id) do
            ce = Map.put(ce, :user, user)
            #|> Map.put(:post_tree, pt)
            Map.put(e, :calendar_event, ce)
          else
            e
          end
        end)
    else
      events
    end

    tags_freq = for event <- events, event.tags_join, tag <- String.split(event.tags_join,",") do
      tag
    end
    |> Enum.frequencies

    tags_freq_sorted = for k <- Enum.sort(Map.keys(tags_freq)), do: {k, tags_freq[k]}

    {events, tags_freq_sorted}
  end


  def events_for_profile(current_start_date_str, user_id, tags_filter, tags_filter_op) do

    {start_date, end_date} = calendar_start_end_date(current_start_date_str)

    events = from(ce in Macs.Calendar.CalendarEvent)
    |> where([ce], ce.user_id == ^user_id)
    |> join(:inner, [ce], e in Macs.Calendar.Event, on: ce.event_id == e.id)
    |> join(:inner, [ce, e], u in assoc(e, :created_by_user))
    |> where([ce, e, cbu], e.event_date >= ^start_date and e.event_date < ^end_date and fragment("? IS NOT TRUE", e.hidden) and is_nil(e.deleted_at))
    |> join(:inner, [ce, e, cbu], u in Macs.Accounts.User, on: ce.user_id == u.id)
    |> join(:left, [ce, e, cbu, u], pt_ce in Macs.Postings.PostTree, on: pt_ce.calendar_event_id == ce.id)
    |> join(:left, [ce, e, cbu, u, pt_ce], pt_e in Macs.Postings.PostTree, on: pt_e.event_id == e.id)
    |> order_by([ce, e, cbu, u, pt_ce, pt_e], [asc: e.event_date, asc: e.start_time, asc: e.id])
    |> join(:left,[ce, e, cbu, u, pt_ce, pt_e], t in assoc(e, :tags))
    |> group_by([ce, e, cbu, u, pt_ce, pt_e, t], [ce.id, e.id, cbu.username, u.id, pt_ce.id, pt_e.id])
    |> select([ce, e, cbu, u, pt_ce, pt_e, t], {ce, e, cbu.username, u.username, pt_ce, pt_e, fragment("string_agg(?,?)", t.name, ",")})
    |> then(fn q ->
      if length(tags_filter) > 0 do
        # arr1 @> arr2 is every item of arr2 in arr1?
        # arr1 && arr2 is any item of arr1 in arr2
        if tags_filter_op == :any do
          having(q, [ce, e, cbu, u, pt_ce, pt_e, t], fragment("array_agg(?) && ?::varchar[]", t.name, ^tags_filter))
        else
          # all
          having(q, [ce, e, cbu, u, pt_ce, pt_e, t], fragment("array_agg(?) @> ?::varchar[]", t.name, ^tags_filter))
        end
      else
        q
      end
    end)
    |> Macs.Repo.all()
    |> Enum.map(fn {ce, e, event_created_by_username, username, pt_ce, pt_e, tags_join} ->
      ce = if ce && username do Map.put(ce, :user, %Macs.Accounts.User{username: username}) else ce end
      ce = if ce && pt_ce do Map.put(ce, :post_tree, pt_ce) else ce end
      e
      |> Map.put(:created_by_user, %{username: event_created_by_username})
      |> Map.put(:calendar_event, ce)
      |> Map.put(:post_tree, pt_e)
      |> Map.put(:tags_join, tags_join)
    end)
    |> add_first_event_of_day

    tags_freq = for event <- events, event.tags_join, tag <- String.split(event.tags_join,",") do
      tag
    end
    |> Enum.frequencies

    tags_freq_sorted = for k <- Enum.sort(Map.keys(tags_freq)), do: {k, tags_freq[k]}

    {events, tags_freq_sorted}
  end

  def event_for_show(event_slug, maybe_user) do

    event = from(e in Macs.Calendar.Event)
    |> where([e], e.slug == ^event_slug)
    |> where([e], fragment("? IS NOT TRUE", e.hidden) and is_nil(e.deleted_at))
    |> join(:left, [e], pt in assoc(e, :post_tree))
    |> select_merge([e, pt], %{post_tree: pt})
    |> join(:left, [e, pt], u in assoc(e, :created_by_user))
    |> select_merge([e, pt, u], %{created_by_user: %{username: u.username}})
    |> join(:left,[e, pt, u], t in assoc(e, :tags))
    |> group_by([e, pt, u, t], [e.id, pt.id, u.username])
    |> select_merge([e, pt, u, t], %{tags_join: fragment("string_agg(?,?)", t.name, ",")})
    |> Macs.Repo.one()
    |> Macs.Calendar.Event.render_text_to_markdown


    event = if user = event && maybe_user do
      calendar_event = Macs.Calendar.CalendarEvent
      |> where([ce], ce.event_id == ^event.id and ce.user_id == ^user.id)
      |> join(:inner, [ce], u in assoc(ce, :user))
      |> select_merge([ce, u], %{user: %{ username: u.username }})
      |> join(:inner, [ce, u], pt in assoc(ce, :post_tree))
      |> select_merge([ce, u, pt], %{post_tree: pt})
      |> Macs.Repo.one
      Map.put(event, :calendar_event, calendar_event)
    else
      event
    end
    
    event
  end
  

  # what to fill the check box with on event/edit
  def event_fill_post_on_frontpage_calendar(event) do
    post_on_frontpage_calendar = (from ce in CalendarEvent, where: ce.calendar_id == ^@frontpage_calendar_id and ce.event_id == ^event.id, select: [:calendar_id, :event_id])
    |> Repo.one

    post_on_frontpage_calendar = if post_on_frontpage_calendar do true else false end

    Map.put(event, :post_on_frontpage_calendar, post_on_frontpage_calendar)
  end

  def event_fill_tags_join(event) do
    tags_join = event.tags
    |> Enum.map(fn tag -> tag.name end)
    |> Enum.join(",")
    Map.put(event, :tags_join, tags_join)
  end

  def set_attend(event, user, to_attend_val) do

    trans_res = Repo.transaction(fn repo ->
      existing_calendar_event = repo.one(from ce in CalendarEvent, where: ce.event_id == ^event.id and ce.user_id == ^user.id)

      if !existing_calendar_event && to_attend_val == CalendarEvent.ref_types.attend_none do
        {event, nil}
      else

        if calendar_event = existing_calendar_event do
          calendar_event = existing_calendar_event || %CalendarEvent{}

          before_attend_val = calendar_event.ref_type

          if before_attend_val == to_attend_val do # the select box should never trigger an onchange for this case, but just in case
            {event, calendar_event}
          else
            calendar_event_cs = CalendarEvent.changeset(calendar_event, %{ref_type: to_attend_val})

            {:ok, calendar_event_after} = repo.update(calendar_event_cs)

            # either of these may be nil when from or to NONE or ROOT
            dec_event_count_column_id = CalendarEvent.ref_type_str_to_event_count_column_id(before_attend_val)
            inc_event_count_column_id = CalendarEvent.ref_type_str_to_event_count_column_id(to_attend_val)

            select_fields = for id <- [dec_event_count_column_id, inc_event_count_column_id], id, do: id

            inc_update_ops = for {op, n} = op_n <- [{dec_event_count_column_id, -1}, {inc_event_count_column_id, 1}], op, do: op_n

            {1, [event_with_new_val]} = Event
            |> where([e], e.id == ^event.id)
            |> select([e], map(e, ^select_fields))
            |> repo.update_all(inc: inc_update_ops)

            event = Map.merge(event, Map.take(event_with_new_val, select_fields))

            {event, calendar_event_after}
          end
        else
          # no existing_calendar_event
          calendar_event_cs = CalendarEvent.changeset(%CalendarEvent{}, %{event_id: event.id,
                                                                          user_id: user.id,
                                                                          ref_type: to_attend_val
                                                                         })
          {:ok, calendar_event} = repo.insert(calendar_event_cs)

          calendar_event = Map.put(calendar_event, :post_count, 0)

          post_tree_cs = Ecto.Changeset.change(%PostTree{}, %{calendar_event_id: calendar_event.id})
          {:ok, _post_tree} = repo.insert(post_tree_cs, on_conflict: :nothing)

          event_count_column_id = CalendarEvent.ref_type_str_to_event_count_column_id(to_attend_val)

          {1, [event_with_new_val]} = Event
          |> where([e], e.id == ^event.id)
          |> select([e], struct(e, [event_count_column_id]))
          |> repo.update_all(inc: [{event_count_column_id, 1}])

          event = Map.put(event, event_count_column_id, Map.get(event_with_new_val, event_count_column_id))


          {event, calendar_event}
        end
      end

    end)

    # return {:ok,_} or {:error, _}
    trans_res
    

  end


  def after_event_change_actions(create_event_res) do
    case create_event_res do
      {:ok, event} ->
        Macs.Notifications.do_notifications_for_event(event)
        {:ok, event}
      {:error, changeset} ->
        {:error, changeset}
    end
  end
end
