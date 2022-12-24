defmodule Macs.Util do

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


  defp insert_children(node, by_parent_id) do
    if children = by_parent_id[node.id] do
      children = Enum.map(children || [], &insert_children(&1, by_parent_id))
      Map.put(node, :children, children)
    else
      node
    end
  end

  def list_to_tree(list) do
    by_parent_id = Enum.group_by(list, fn elem -> Map.get(elem,:parent_post_id, nil) end)
    require Logger
    Logger.warn(inspect(by_parent_id))

    Enum.map(by_parent_id[nil], fn node -> insert_children(node, by_parent_id) end)
  end

end
