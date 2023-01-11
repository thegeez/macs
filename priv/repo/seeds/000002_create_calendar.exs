forumadmin_user = Macs.Repo.get_by!(Macs.Accounts.User, username: "forumadmin")

calendar_cs = Macs.Calendar.Calendar.changeset(%Macs.Calendar.Calendar{}, %{created_by_user_id: forumadmin_user.id})
res = Macs.Repo.insert(calendar_cs)

IO.puts("Created calendar: #{inspect(res)}")
