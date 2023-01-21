defmodule Macs.Calendar.CalendarEvent do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Accounts.User
  alias Macs.Calendar.Calendar
  alias Macs.Calendar.Event

  alias Macs.Postings.PostTree

  @ref_types %{root: "ROOT",
               attend_perform: "ATTEND_PERFORM",
               attend_organise: "ATTEND_ORGANISE",
               attend_audience: "ATTEND_AUDIENCE",
               attend_interested: "ATTEND_INTERESTED",
               attend_none: "NONE"
  } # maybe later "EMBED | SHARE etc"

  @ref_type_str_to_kw Map.new(@ref_types, fn {k,v} -> {v, k} end)

  #higher is prefered
  @ref_type_order %{attend_perform: 50,
                    attend_organise: 40,
                    attend_audience: 30,
                    attend_interested: 20,
                    root: 0,
                    attend_none: -1 # when user went from attending to not attending, calendar_event is kept
                    }

  def ref_types do
    @ref_types
  end

  def ref_type_score(calendar_event) do
    @ref_type_order[@ref_type_str_to_kw[calendar_event.ref_type]] || 0
  end

  def ref_type_str_to_event_count_column_id(ref_type_str) do
    case ref_type_str do
      "ATTEND_INTERESTED" -> :attend_interested_count
      "ATTEND_AUDIENCE" -> :attend_audience_count
      "ATTEND_PERFORM" -> :attend_perform_count
      "ATTEND_ORGANISE" -> :attend_organise_count
      "NONE" -> nil
      _ -> raise "CalendarEvent has not mapping for ref_type_str"
    end
  end

  schema "calendars_events" do
    belongs_to :calendar, Calendar
    belongs_to :user, User
    belongs_to :event, Event

    field :ref_type, :string

    # for attending events
    field :post_count, :integer

    has_one :post_tree, PostTree

    timestamps()
  end

  def changeset(struct, params \\ %{}) do
    struct
    |> cast(params, [:calendar_id, :user_id, :event_id, :ref_type])
    |> validate_inclusion(:ref_type, Map.values(@ref_types))
    |> validate_required([:event_id, :ref_type])
    |> Macs.Util.validate_exactly_one_of([:calendar_id, :user_id])
    |> unique_constraint(:notification_unique, name: :calendar_event_unique)
  end


  def allowed_to_post_reply(calendar_event, user) do
    true
  end
end
