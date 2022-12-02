defmodule Macs.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      # Start the Ecto repository
      Macs.Repo,
      # Start the Telemetry supervisor
      MacsWeb.Telemetry,
      # Start the PubSub system
      {Phoenix.PubSub, name: Macs.PubSub},
      # Start the Endpoint (http/https)
      MacsWeb.Endpoint
      # Start a worker by calling: Macs.Worker.start_link(arg)
      # {Macs.Worker, arg}
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Macs.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    MacsWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
