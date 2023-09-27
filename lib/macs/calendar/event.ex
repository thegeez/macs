defmodule Macs.Calendar.Event do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Postings.PostTree
  alias Macs.Accounts.User
  alias Macs.Calendar.Calendar
  alias Macs.Calendar.CalendarEvent

  alias Macs.Taggable.Tagging

  schema "events" do
    field :event_date, :naive_datetime
    field :start_time, :time

    field :title, :string
    field :slug, :string

    field :header_image_url, :string
    
    field :body, :string

    belongs_to :created_by_user, User

    field :hidden, :boolean
    field :deleted_at, :naive_datetime

    field :post_count, :integer

    many_to_many :calendars, Calendar, join_through: CalendarEvent #"calendars_events"
    many_to_many :user_calendars, User, join_through: "calendars_events", join_keys: [event_id: :id, user_id: :id]

    has_many :user_joins, CalendarEvent, where: [user_id: {:not, nil}]

    has_one :post_tree, PostTree

    field :attend_interested_count, :integer
    field :attend_audience_count, :integer
    field :attend_perform_count, :integer
    field :attend_organise_count, :integer

    field :button_link, :string
    field :button_text, :string

    has_many :taggings, Tagging, on_replace: :delete # on_replace: :delete for Calendar.update_event_tags
    has_many :tags, through: [:taggings, :tag]

    timestamps()

    # for event new/edit
    field :post_on_frontpage_calendar, :boolean, virtual: true
    field :tags_join, :string, virtual: true
    
  end

  @doc false
  def create_event_changeset(event, attrs) do
    # event_date: %{year: "2022", month: "1", day: "22", hour: "0", minute: "0" } if date_select
    # event_date nil or "2023-02-26" if date_input

    attrs = Macs.Util.update_proper_date_struct(attrs, :event_date)

    event
    |> cast(attrs, [:title, :event_date, :start_time, :created_by_user_id, :header_image_url, :body, :button_link, :button_text, :post_on_frontpage_calendar])
    |> validate_required([:title, :event_date, :start_time, :created_by_user_id])
    |> validate_length(:title, min: 10, max: 160)
    |> validate_length(:body, max: 4000)
    |> Macs.Util.put_slug_with_date(:slug, :title, :event_date)
    |> validate_required([:slug])
    |> unique_constraint(:slug)
    |> Macs.Util.validate_is_not_past_date(:event_date)
    |> validate_button_link_and_text
    |> validate_header_image_url
  end


  def validate_header_image_url(changeset) do
    header_image_url = Ecto.Changeset.get_field(changeset, :header_image_url)
    if is_nil(header_image_url) do
      changeset
    else
      changeset = if !String.starts_with?(header_image_url, "http") do
        changeset
        |> add_error(:header_image_url, "The link must start with http")
      else
        changeset
      end
      changeset
    end
  end

  
  def validate_button_link_and_text(changeset) do
    button_link = Ecto.Changeset.get_field(changeset, :button_link)
    button_text = Ecto.Changeset.get_field(changeset, :button_text)
    
    if is_nil(button_link) do
      changeset
    else
      if is_nil(button_text) do
        changeset
        |> add_error(:button_link, "Must set both button link and text")
        |> add_error(:button_text, "Must set both button link and text")
      else

        changeset = if !String.starts_with?(button_link, "http") do
          changeset
          |> add_error(:button_link, "The link must start with http")
        else
          changeset
        end

        changeset
        |> validate_inclusion(:button_text, ["Website", "Tickets"])
      end
    end
  end

  def user_can_edit(user, event) do
    if user == nil || event == nil do
      false
    else
    (user.id == event.created_by_user_id) || user.is_master
    end
  end


  def allowed_to_post_reply(event, user) do
    cond do
      user == nil -> false
      event == nil -> false
      # event.hidden -> false
      #topic.locked -> false
      #topic.deleted -> false
      allowed_to_view(event, user) -> true
    end
  end

  def allowed_to_view(_event, _user) do
    true
  end


  def render_text_to_markdown(nil) do
    nil
  end
  def render_text_to_markdown(event) do
    event_markdown = Macs.Util.to_markdown(event.body)

    Map.put(event, :markdown, event_markdown)
  end

end
