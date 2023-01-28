defmodule Macs.Accounts.UserNotifier do
  import Swoosh.Email

  alias Macs.Mailer

  @email_from_name "Spotlight Board"

  @email_from_address "email@spotlightboard.com"

  @email_signed_and_footer """
    Cheers,
    SpotlightBoard.com

    Standup and Improv calendar
    """
  
  # Delivers the email using the application mailer.
  defp deliver(recipient, subject, body) do
    email =
      new()
      |> to(recipient)
      |> from({@email_from_name, @email_from_address})
      |> subject(subject)
      |> text_body(body)

    with {:ok, _metadata} <- Mailer.deliver(email) do
      {:ok, email}
    end
  end

  @doc """
  Deliver instructions to confirm account.
  """
  def deliver_confirmation_instructions(user, url) do
    deliver(user.email, "Confirmation instructions for SpotlightBoard.com", """

    Hi #{user.username},

    You can confirm your account by visiting the URL below:

    #{url}

    If you didn't create an account with us, please ignore this.

    #{ @email_signed_and_footer }
    """)
  end

  @doc """
  Deliver instructions to reset a user password.
  """
  def deliver_reset_password_instructions(user, url) do
    deliver(user.email, "Reset password instructions for SpotlightBoard.com", """

    Hi #{user.username},

    You can reset your password by visiting the URL below:

    #{url}

    If you didn't request this change, please ignore this.

    #{@email_signed_and_footer}
    """)
  end

  @doc """
  Deliver instructions to update a user email.
  """
  def deliver_update_email_instructions(user, url) do
    deliver(user.email, "Update email instructions for SpotlightBoard.com", """

    Hi #{user.username},

    You can change your email by visiting the URL below:

    #{url}

    If you didn't request this change, please ignore this.

    #{ @email_signed_and_footer }
    """)
  end
end
