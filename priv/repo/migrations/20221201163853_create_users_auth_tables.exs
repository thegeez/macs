defmodule Macs.Repo.Migrations.CreateUsersAuthTables do
  use Ecto.Migration

  def change do
    execute "CREATE EXTENSION IF NOT EXISTS citext", ""

    create table(:users) do
      # add :username, :string, null: false # added with 20221201168888_add_users_auth_username
      add :email, :citext, null: false
      add :hashed_password, :string, null: false
      add :confirmed_at, :naive_datetime

      # add :deleted_at, :naive_datetime # added with 20230102180753_add_user_deleted_at.exs
      # add :is_blocked, :boolean, default: false # added with 20221202153604_add_is_blocked_to_users
      # add :is_master, :boolean, default: false # added with 20221205150148_add_user_master
      # add :notification_count, :integer, default: 0, null: false # added with 20230106150742_add_user_notifications.exs
      
      timestamps()
    end

    create unique_index(:users, [:email])
    # create unique_index(:users, [:username])  # added with 20221201168888_add_users_auth_username

    create table(:users_tokens) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :token, :binary, null: false
      add :context, :string, null: false
      add :sent_to, :string
      timestamps(updated_at: false)
    end

    create index(:users_tokens, [:user_id])
    create unique_index(:users_tokens, [:context, :token])
  end
end
