defmodule Macs.AccountsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Macs.Accounts` context.
  """

  alias Macs.Repo
  alias Macs.Accounts.{User, UserToken}

  def unique_username() do
    rand_int = System.unique_integer()
    rand_slug = if rand_int < 0 do
      rand_int * -1
    else
      rand_int
    end
    "user#{rand_slug}"
  end
  def valid_user_password, do: "hello world!"

  # for tests that use email only
  def unique_user_email() do
    "#{unique_username()}@example.com"
  end


  def valid_user_attributes(attrs \\ %{}) do
    username = attrs[:username] || unique_username()

    Enum.into(attrs, %{
      username: username,
      email: "#{username}@example.com",
      password: valid_user_password()
    })
  end

  def user_fixture(attrs \\ %{}, opts \\ []) do
    {:ok, user} =
      attrs
      |> valid_user_attributes()
      |> Macs.Accounts.register_user()

    if Keyword.get(opts, :confirmed, true) do
      # need to click link in confirmation email before user can be logged in
      Repo.transaction(confirm_user_multi(user))
    end

    user
  end

  def extract_user_token(fun) do
    {:ok, captured_email} = fun.(&"[TOKEN]#{&1}[TOKEN]")
    [_, token | _] = String.split(captured_email.text_body, "[TOKEN]")
    token
  end

  defp confirm_user_multi(user) do
    Ecto.Multi.new()
    |> Ecto.Multi.update(:user, User.confirm_changeset(user))
    |> Ecto.Multi.delete_all(:token, UserToken.user_and_contexts_query(user, ["confirm"]))
  end
end
