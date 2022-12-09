defmodule Macs.Repo.Migrations.AddUserMaster do
  use Ecto.Migration

  def change do
    alter table(:users) do
      add_if_not_exists(:is_master, :boolean, default: false)
    end
  end
end
