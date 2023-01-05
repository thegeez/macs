defmodule MacsWeb.UserSessionController do
  use MacsWeb, :controller

  alias Macs.Accounts
  alias MacsWeb.UserAuth

  def new(conn, params) do
    return_to = Map.get(params, "return_to", nil)

    conn
    |> UserAuth.store_return_to(return_to)
    |> render("new.html", error_message: nil)
  end

  def create(conn, %{"user" => user_params}) do
    %{"username" => username, "password" => password} = user_params

    with {:ok, user} <- Accounts.get_user_by_username_and_password(username, password) do
      UserAuth.log_in_user(conn, user, user_params)
    else
      {:error, :bad_username_or_password} ->
        render(conn, "new.html", error_message: "Invalid username or password")

      {:error, :not_confirmed} ->
        user = Accounts.get_user_by_username(username)

        Accounts.deliver_user_confirmation_instructions(user, &Routes.user_confirmation_url(conn, :edit, &1))

        render(conn, "new.html", error_message: "Please confirm your email before signing in. An email confirmation has been sent to you")
      {:error, :user_blocked} ->
        render(conn, "new.html", error_message: "Your account has been locked")
    end
  end

  def delete(conn, _params) do
    conn
    |> put_flash(:info, "Logged out successfully.")
    |> UserAuth.log_out_user()
  end
end
