defmodule Macs.Calendar.CalendarEvent do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Accounts.User
  alias Macs.Calendar.Calendar
  alias Macs.Calendar.Event

  alias Macs.Postings.PostTree

  @ref_types %{root: "ROOT",
               attend_perform: "ATTEND_PERFORM"} # maybe later "EMBED | SHARE etc"

  @ref_type_str_to_kw Map.new(@ref_types, fn {k,v} -> {v, k} end)

  #higher is prefered
  @ref_type_order %{attend_perform: 50,
                    root: 0}

  def ref_types do
    @ref_types
  end

  def ref_type_score(calendar_event) do
    @ref_type_order[@ref_type_str_to_kw[calendar_event.ref_type]] || 0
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
    params = Map.put_new(params, if params[:event_id] do :ref_type else "ref_type" end, @ref_types.root)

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
