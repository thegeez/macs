# run with
# mix run priv/cmd/unblock.exs userid username

[user_id_str, username] = case System.argv do
                            [user_id_str, username] -> [user_id_str, username]
                            _ -> IO.puts("run with mix run priv/cmd/unblock.exs userid username")
                          end
user_id = String.to_integer(user_id_str)

IO.puts("Unblocking user: #{user_id}")

user = Macs.Repo.get!(Macs.Accounts.User, user_id)

import Ecto.Query
all_posts_by_user_q = (from p in Macs.Forum.Post, where: p.user_id == ^user_id)
{undeleted_posts_count, _dt} = Macs.Repo.update_all(all_posts_by_user_q, set: [deleted_at: nil])
IO.puts("Undeleted #{undeleted_posts_count} posts")

# username is not valid in a changeset, so bypass that
undeleted_user_res = Macs.Repo.update_all((from u in Macs.Accounts.User, where: u.id == ^user_id), [set: [deleted_at: nil], set: [username: username]])

IO.puts("Undeleted user #{inspect(undeleted_user_res)}")
