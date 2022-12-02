defmodule Macs.Repo do
  use Ecto.Repo,
    otp_app: :macs,
    adapter: Ecto.Adapters.Postgres
end
