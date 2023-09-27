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
    |> String.replace(~r/--*/, "_")
    |> String.replace(~r/__*/, "_")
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

  def validate_slug(changeset, slug_kw) do
    slug_str = Ecto.Changeset.get_field(changeset, slug_kw)

    allowed_slug_str = slugify(slug_str)
    if slug_str == allowed_slug_str do
      changeset
    else
      Ecto.Changeset.add_error(changeset, slug_kw, "needs to be lowercase and without spaces")
    end
  end
  
  def put_slug_with_date(changeset, slug_kw, source_kw, date_kw) do
    # always change slug if date changed
    # only use the original title for a slug, so do not change the slug when the title changed

    if Ecto.Changeset.get_change(changeset, source_kw) && !Ecto.Changeset.get_change(changeset, date_kw) do
      # only the title changed, do not set a new slug
      changeset
    else

      source = Ecto.Changeset.get_field(changeset, source_kw)
      date = Ecto.Changeset.get_field(changeset, date_kw)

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
      if is_map(event_date) do
        event_date
        |> Map.put_new(hour_key, "0")
        |> Map.put_new(minute_key, "0")
      else
        case String.split(event_date, "-") do
          [year_str, month_str, day_str] -> %{year: year_str, month: month_str, day: day_str, hour: "0", minute: "0"}
          _ -> %{year: "2000", month: "1", day: "1", hour: "0", minute: "0"}
        end
      end
    end)
    attrs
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


  def parse_page_n_param(params) do
    try do
      page = params["page"]
      if is_number(page) do
        page
      else
        String.to_integer(page)
      end
    rescue
      _ -> 1
    end
  end

  def parse_per_page_n_param(params) do
    try do
      per_page = params["per_page"]
      if is_number(per_page) do
        per_page
      else
        String.to_integer(per_page)
      end
    rescue
      _ -> Macs.Postings.post_tree_posts_per_page()
    end
  end



  def md_postprocessor({"a", attrs, contents, _meta}) do
    {"a", attrs ++ [{"rel","nofollow"}], contents, %{}}
  end
  # # disabled as user uploaded images should not be clickable!
  # def md_postprocessor({"img", attrs, _contents, meta}) do
  #   url = Enum.find_value(attrs,
  #     fn {"src", src} -> src
  #        _attr -> nil end)
  #   img_elem = {"img", attrs ++ [{"class", "md_image"}], nil, meta}

  #   if url do
  #     {:replace, {"a", [{"href", url}, {"rel","nofollow"}, {"target", "_blank"}], [img_elem], %{}}}
  #   else
  #     img_elem
  #   end
  # end
  require Integer
  def md_postprocessor(text) when is_binary(text) do
    at_parts = Regex.split(~r/@(\w+)/, text, include_captures: true)

    new_node = for {piece, i} <- Enum.with_index(at_parts), into: [] do
      if Integer.is_odd(i) do
        username = String.trim(piece, "@")
        {"a", [{"href", "/u/" <> username}], [username], %{}}
      else
        [piece]
      end
    end
    {"span", [], new_node, %{}}
  end
  def md_postprocessor(node) do
    node
  end

  def to_markdown(nil), do: nil
  def to_markdown(text) do
    earmark_options =  %Earmark.Options{smartypants: false, # do not user curly quotes
                                        postprocessor: &md_postprocessor/1
                                       }
    
    text_markdown = case Earmark.as_html(text, earmark_options) do
                      {:ok, md, _msgs} -> md
                      _ -> Phoenix.HTML.html_escape(text)
                    end
    text_markdown
  end
  
end
