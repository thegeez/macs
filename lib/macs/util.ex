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
end
