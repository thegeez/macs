IO.puts("Adding seed accounts")

password_from_env = System.get_env("MASTER_SEEDS_PASSWORD")

if !password_from_env || String.length(password_from_env) < 3 do raise "Set MASTER_SEEDS_PASSWORD !" end

# no username validation! (to allow shorter usernames)
add_user = fn attrs ->
  res = %Macs.Accounts.User{}
  |> Ecto.Changeset.cast(attrs, [:username, :email, :password, :is_master])
  |> Macs.Accounts.User.validate_email
  |> Macs.Accounts.User.validate_password([])
  |> Macs.Accounts.User.confirm_changeset
  |> Macs.Repo.insert(on_conflict: :nothing)
  IO.puts("res")
  IO.inspect(res)
end

user_one = %{username: "admin",
             email: "hello+admin@spotlightboard.com",
             password: password_from_env,
             is_master: true}

add_user.(user_one)

user_two = %{username: "gijs",
             email: "hello+gijs@spotlightboard.com",
             password: password_from_env}

add_user.(user_two)

user_three = %{username: "calendar",
               email: "hello+calendar@spotlightboard.com",
               password: password_from_env}

add_user.(user_three)
