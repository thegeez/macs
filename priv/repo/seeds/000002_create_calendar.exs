# run in shell
# {:ok, forumadmin_user} = Macs.Accounts.User.registration_changeset(%Macs.Accounts.User{}, %{username: "forumadmin", email: <EMAIL>, password: <PASSWORD>}) |> Ecto.Changeset.change(%{is_master: true}) |> Macs.Repo.insert()

forumadmin_user = Macs.Repo.get_by!(Macs.Accounts.User, username: "forumadmin")

calendar_cs = Macs.Calendar.Calendar.changeset(%Macs.Calendar.Calendar{}, %{created_by_user_id: forumadmin_user.id})
res = Macs.Repo.insert(calendar_cs, on_conflict: :nothing)

IO.puts("Created calendar: #{inspect(res)}")
