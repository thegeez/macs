IO.puts("hello world")

current_start_date_str = "2023-01-18"

events = Macs.Calendar.events_for_frontpage(current_start_date_str)

IO.puts("cal_events #{length(events)}")

events = Enum.sort_by(events, fn e -> e.event_date end,
  fn e_left, e_right ->
    case NaiveDateTime.compare(e_left, e_right) do
      :lt -> true
      :eq -> true
      :gt -> false
    end
  end)
for event <- events do
    IO.puts("#{event.event_date}")
end
