defmodule Macs.Repo do
  use Ecto.Repo,
    otp_app: :macs,
    adapter: Ecto.Adapters.Postgres

  use Phoenix.Pagination, per_page: 15
end
