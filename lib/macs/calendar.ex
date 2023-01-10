defmodule Macs.Calendar do
  @moduledoc """
  The Calendar
  """

  import Ecto.Query, warn: false
  alias Macs.Repo

  def calendar_data(event_links, start_date_string) do
    # event_links {"09-10": "E20220910 anchor"} from event month-day to event key for anchor links
    default_tz = "Europe/Paris" # TODO from param/connection
    start_time = case start_date_string && Timex.parse(start_date_string, "{YYYY}-{0M}-{D}") do
                   {:ok, result} -> result
                   _ -> Timex.now(default_tz)
                 end

    start_date = Timex.to_date(start_time)

    month = start_date.month # 1 - 12
    month_day = start_date.day # 1 - 31
    week_day = Timex.weekday(start_time, :sunday) # 1 = Sunday, 7 = Saturday
    year = start_date.year
    
    time_fields = %{time_now: start_time,
                    month: month, 
                    month_day: month_day,
                    week_day: week_day,
                    year: year }

    date_str_maker = fn year, month, month_day ->
      Enum.join([year,
                 String.pad_leading("#{month}", 2, "0"),
                 String.pad_leading("#{month_day}", 2, "0")],
        "-")
    end
    start_date_str = date_str_maker.(year, month, month_day)
    prev_start_date_str = case month do
                            1 -> date_str_maker.((year - 1), 12, month_day)
                            _ -> date_str_maker.(year, (month - 1), month_day)
                          end

    next_start_date_str = case month do
                            12 -> date_str_maker.((year + 1), 1, month_day)
                            _ -> date_str_maker.(year, (month + 1), month_day)
                          end

    today_time = Timex.now(default_tz) |> Timex.to_date
    today_month = today_time.month
    today_day = today_time.day

    first_monday_n = month_day - (if week_day == 1 do 6 else week_day - 2 end)

    {month, prev_year} = if first_monday_n < 1 do # calendar starts with the tail end of a month
      {month - 1, year}
    else
      {month, year}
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

    day_blocks = Enum.reduce(1..6, vars, fn row, vars ->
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
  
end
