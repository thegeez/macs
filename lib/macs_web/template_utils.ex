defmodule MacsWeb.TemplateUtils do

  use Phoenix.HTML
  
  use Timex
  
  def time_ago_tag(ecto_time) do
    ago_str = Timex.from_now(ecto_time)
    raw("<span title=\"#{ecto_time}\">#{ago_str}</span>")
  end

  def content_tag_if(condition, name, attrs, [do: content]) do
    if condition do
      content_tag name, attrs, [do: content]
    else
      content
    end
  end
end
