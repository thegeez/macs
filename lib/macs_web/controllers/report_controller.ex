defmodule MacsWeb.ReportController do
  use MacsWeb, :controller

  alias Macs.Util.Report

  alias Macs.Repo

  @flash_thanks_msg "Thank you for your report"

  def create_report(conn, %{"report_object_type" => report_object_type_str, "report_object_id" => report_object_id_str} = params) do

    %{id: reporting_user_id} = conn.assigns.current_user # will fail if not logged in

    report_object_id = String.to_integer(report_object_id_str)

    report_params = case report_object_type_str do
                      "post" -> %{post_id: report_object_id}
                      "topic" -> %{topic_id: report_object_id}
                      "user" -> %{user_id: report_object_id}
                      "event" -> %{event_id: report_object_id}
                    end


    report_params = Map.put(report_params, :reporting_user_id, reporting_user_id)

    insert_report_res = %Report{}
    |> Report.changeset(report_params)
    |> Repo.insert()

    case insert_report_res do
      {:ok, _report} ->
        to_url = Map.get(params, "return_to", Routes.forum_path(conn, :index))

        conn
        |> put_flash(:info, @flash_thanks_msg)
        |> redirect(to: to_url)

      {:error, changeset} ->
        text(conn,"The report could not be saved #{inspect(changeset)}")
    end
  end
end
