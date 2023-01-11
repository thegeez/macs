defmodule Macs.Util do

  def naive_now() do
    NaiveDateTime.truncate(NaiveDateTime.utc_now(), :second)
  end
  
  def slugify(str) when is_binary(str) do
    str
    |> String.trim()
    |> String.normalize(:nfd)
    |> String.replace(~r/\s\s+/, " ")
    |> String.replace(~r/[^A-z\s\d-]/u, "")
    |> String.replace(~r/\s/, "_")
    |> String.replace(~r/--+/, "_")
    |> String.downcase()
  end

  def put_slug(changeset, slug_kw, source_kw) do
    source = Ecto.Changeset.get_change(changeset, source_kw)

    if source == nil do
      # the error is that the source_kw was required but not found
      changeset
      |> Ecto.Changeset.validate_required([source_kw])
    else
      slug = slugify(source)

      changeset
      |> Ecto.Changeset.put_change(slug_kw, slug)
    end
  end

  def put_slug_with_date(changeset, slug_kw, source_kw, date_kw) do
    source = Ecto.Changeset.get_change(changeset, source_kw)
    date = Ecto.Changeset.get_change(changeset, date_kw)

    if source == nil || date == nil do
      # the error is that the source_kw was required but not found
      changeset
      |> Ecto.Changeset.validate_required([source_kw, date_kw])
    else
      slug = slugify(source)
      slug = "#{date.year}" <> String.pad_leading("#{date.month}", 2,"0") <> String.pad_leading("#{date.day}", 2, "0") <> "_#{slug}"

      changeset
      |> Ecto.Changeset.put_change(slug_kw, slug)
    end
  end


  defp insert_children(node, by_parent_id) do
    if children = by_parent_id[node.id] do
      children = Enum.map(children || [], &insert_children(&1, by_parent_id))
      Map.put(node, :children, children)
    else
      node
    end
  end


  def list_to_tree([]) do
    []
  end
  
  def list_to_tree(list) do
    by_parent_id = Enum.group_by(list, fn elem -> Map.get(elem,:parent_post_id, nil) end)

    Enum.map(by_parent_id[nil], fn node -> insert_children(node, by_parent_id) end)
  end

  
  def validate_exactly_one_of(changeset, fields) do
    set_fields = Enum.filter(fields, fn field -> Ecto.Changeset.get_field(changeset, field, nil) end)
    if length(set_fields) == 1 do
      changeset
    else
      error_fields = if length(set_fields) == 0 do fields else set_fields end
      Enum.reduce(error_fields, changeset, fn field, acc ->
        Ecto.Changeset.add_error(acc, field, "Need to have 1 and only 1 polymorphic belongs to")
      end)
    end
  end

  def update_proper_date_struct(attrs, attr_kw) do
    # if the input lacked to hour and minute keys, which are required, add them here
    # event_date: %{year: "2022", month: "1", day: "22", hour: "0", minute: "0" }
    [attr_key, hour_key, minute_key] = if attrs[attr_kw] do
      [attr_kw, :hour, :minute]
    else
      [Atom.to_string(attr_kw), "hour", "minute"]
    end
    attrs = Map.update(attrs, attr_key, nil, fn event_date ->
      event_date
      |> Map.put_new(hour_key, "0")
      |> Map.put_new(minute_key, "0")
    end)
  end
  
  def validate_is_not_past_date(changeset, attr_kw) do
    source = Ecto.Changeset.get_change(changeset, attr_kw)

    if source == nil do
      # the error is that the source_kw was required but not found
      changeset
    else
      today_t = Timex.today()

      # source is already NaiveDateTime after cast
      
      source_t = Timex.set(today_t, [year: source.year,
                                     month: source.month,
                                     day: source.day])

      not_past_date = !Timex.before?(source_t, today_t)

      if not_past_date do
        changeset
      else
        Ecto.Changeset.add_error(changeset, attr_kw, "The date must not be in the past")
      end
    end
  end

end
