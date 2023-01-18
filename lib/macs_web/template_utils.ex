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

  def link_hx(name, attrs) do
    {:data, data} = List.keyfind(attrs, :data, 0, {:data, []})

    hx_target = List.keyfind(data, :"hx-target", 0)

    if hx_target do
      {:to, to} = List.keyfind(attrs, :to, 0)

      data = data ++ ["hx-get": to]

      link name, attrs ++ [data: data]
    else
      link name, attrs
    end

  end
end
