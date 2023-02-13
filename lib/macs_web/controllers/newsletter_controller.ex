defmodule MacsWeb.NewsletterController do
  use MacsWeb, :controller

  @spotlightboard_weekly_newsletter_list_id "158dd8cb-7ef3-46ae-a2f1-5bc0e559c759"
  
  defp send_create_contact(api_key, email) do
    method = :put
    url = "https://api.sendgrid.com/v3/marketing/contacts"
    headers = ["Authorization": "Bearer #{api_key}", "Content-Type": "application/json"]
    {:ok, payload} = Jason.encode(%{
          "list_ids" => [@spotlightboard_weekly_newsletter_list_id],
          "contacts" => [%{"email" => email}]})
    options = []
    res = :hackney.request(method, url, headers, payload, options)
    res
  end

  def signup(conn, params) do
    # params %{"_csrf_token" => "Fj1SBRkHelsrTFgAIz8_fAkdYiQSPRUvEWgFiQK9oa0kdHeLAH6UpuSC", "newsletter_signup" => %{"email" => "hello@hahah.com"}}

    %{"newsletter_signup" => %{"email" => email}} = params

    if !String.match?(email, ~r/@/) do
      text(conn, "Cannot signup with an invalid email address")
    else
      with {:ok, settings} <- Application.fetch_env(:macs, :newsletter_signup),
           api_key = Keyword.get(settings, :api_key),
           {:ok, 202, _resp_headers, _body_ref} <- send_create_contact(api_key, email)
        do
        text(conn, "You have signed up for the weekly newsletter")
        else
          _ -> text(conn, "Cannot sign you up to the newsletter at this time")
      end
    end
  end


  defp request_newsletter_subscriber_count(api_key) do
    method = :get
    url = "https://api.sendgrid.com/v3/marketing/lists/#{@spotlightboard_weekly_newsletter_list_id}/contacts/count"
    headers = ["Authorization": "Bearer #{api_key}"]
    payload = ""
    options = []
    res = :hackney.request(method, url, headers, payload, options)
    res
  end

  def get_newsletter_subscriber_count(conn, _params) do
    with {:ok, settings} <- Application.fetch_env(:macs, :newsletter_signup),
         api_key = Keyword.get(settings, :api_key),
         res = request_newsletter_subscriber_count(api_key),
      IO.inspect(res),
         {:ok, 200, _resp_headers, client_ref} <- res,
         {:ok, json_body_str} = :hackney.body(client_ref),
         {:ok, json_body} = Jason.decode(json_body_str),
         %{"contact_count" => contact_count} = json_body
      do
      text(conn, "#{contact_count}")
      else
        _ -> text(conn, "Error getting newsletter subscriber count")
    end
  end
end

