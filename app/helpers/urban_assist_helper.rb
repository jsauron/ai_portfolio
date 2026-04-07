# frozen_string_literal: true

module UrbanAssistHelper
  def urban_assist_markdown(text)
    return "".html_safe if text.blank?

    renderer = Redcarpet::Render::HTML.new(hard_wrap: true, filter_html: true)
    extensions = {
      autolink: true,
      tables: true,
      fenced_code_blocks: true,
      strikethrough: true
    }
    markdown = Redcarpet::Markdown.new(renderer, extensions)
    markdown.render(text).html_safe
  end
end
