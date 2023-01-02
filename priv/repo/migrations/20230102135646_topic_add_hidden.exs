defmodule Macs.Repo.Migrations.TopicAddHidden do
  use Ecto.Migration

  def change do
    alter table(:topics) do
      add :hidden, :boolean, default: false, null: false
    end
  end
end
