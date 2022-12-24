defmodule Macs.Repo.Migrations.PostTextSizeLarger do
  use Ecto.Migration

  def change do
    alter table(:posts) do
      modify :text, :text
    end
  end
end
