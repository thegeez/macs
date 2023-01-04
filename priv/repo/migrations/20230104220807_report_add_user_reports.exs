defmodule Macs.Repo.Migrations.ReportAddUserReports do
  use Ecto.Migration

  def change do
    alter table(:reports) do
      add :user_id, references(:users, on_delete: :nothing)
    end
  end
end
