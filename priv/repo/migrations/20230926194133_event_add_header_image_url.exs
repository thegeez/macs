defmodule Macs.Repo.Migrations.EventAddHeaderImageUrl do
  use Ecto.Migration

  def change do
    alter table(:events) do
      add :header_image_url, :string

    end

  end
end
