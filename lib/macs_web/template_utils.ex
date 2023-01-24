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

  def max_length_markdown(nil), do: nil

  def max_length_markdown(text) do
    length_cut_off = 500
    if String.length(text) > length_cut_off do
      id = "long_text_#{Ecto.UUID.generate}"

      {first_part, second_part} = String.split_at(text, length_cut_off)

      split_pat = ~r{\n}
      split_res = String.split(second_part, split_pat, parts: 2)

      if length(split_res) == 1 do
        raw(Macs.Util.to_markdown(text)) # can't do meaning full split
      else
        [before_cut, after_cut] = split_res

        main_part = Enum.join([first_part, before_cut])
        main_part = raw(Macs.Util.to_markdown(main_part))
        extra_part = raw(Macs.Util.to_markdown(after_cut))
        
        content_tag("div",
          [content_tag("div",main_part),
           content_tag("div",extra_part, class: "more_text"),
           content_tag("a","Show more", class: "show_more", href: "", onclick: "hx_toggle_show_more('##{id}')"),
           content_tag("a","Show less", class: "show_less", href: "", onclick: "hx_toggle_show_more('##{id}')")],
          [class: "long_text closed",
           id: id])
      end
    else
      raw(Macs.Util.to_markdown(text))
    end
  end
end
