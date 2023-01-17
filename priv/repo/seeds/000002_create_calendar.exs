# run in shell
# {:ok, forumadmin_user} = Macs.Accounts.User.registration_changeset(%Macs.Accounts.User{}, %{username: "forumadmin", email: <EMAIL>, password: <PASSWORD>}) |> Ecto.Changeset.change(%{is_master: true}) |> Macs.Repo.insert()

cal_exists = Macs.Repo.get(Macs.Calendar.Calendar, 1)

if cal_exists do
  IO.puts("Calendar with id 1 exists!")
else
  cals = Macs.Repo.all(Macs.Calendar.Calendar)
  if length(cals) > 0 do
    raise "Calendars already exist, creating on will not get id 1!!!!!!"
  else
    forumadmin_user = Macs.Repo.get_by!(Macs.Accounts.User, username: "forumadmin")
    
    calendar_cs = Macs.Calendar.Calendar.changeset(%Macs.Calendar.Calendar{}, %{created_by_user_id: forumadmin_user.id})
    res = Macs.Repo.insert(calendar_cs, on_conflict: :nothing)

    IO.puts("Created calendar: #{inspect(res)}")
    {:ok, %{id: 1}} = res
  end
end
