defmodule Macs.Repo do
  use Ecto.Repo,
    otp_app: :macs,
    adapter: Ecto.Adapters.Postgres

  use Phoenix.Pagination, per_page: 15


  def scoped_paginate(query, params, prefix, opts \\ []) do
    scoped_params = %{"page" => params[prefix <> "_page"],
                      "per_page" => params[prefix <> "_per_page"]}
    opts = opts ++ [window: 100]
    {results, pagination} = paginate(query, scoped_params, opts)

    pagination = Map.put(pagination, :prefix, prefix)

    {results, pagination}
  end
end
