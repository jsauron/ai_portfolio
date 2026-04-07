# frozen_string_literal: true

module UrbanAssistHelper
  # Retire les mentions de code INSEE du texte assistant (affichage grand public).
  # Les tool calls conservent insee_code pour les cartes / session.
  ASSISTANT_INSEE_STRIP = [
    /\s*[—–-]\s*code\s+INSEE\s+(?:2[AB]\d{3}|\d{5})\b/im,
    /\s*,\s*code\s+INSEE\s+(?:2[AB]\d{3}|\d{5})\b/im,
    /\(\s*code\s+INSEE\s+(?:2[AB]\d{3}|\d{5})\s*\)/im,
    /\bcode\s+INSEE\s*:?\s*(?:2[AB]\d{3}|\d{5})\b/im,
    /\(\s*INSEE\s+(?:2[AB]\d{3}|\d{5})\s*\)/im
  ].freeze

  def urban_assist_message_html(message)
    raw = message.content.to_s
    raw = strip_insee_for_assistant_display(raw) if message.role == "assistant"
    urban_assist_markdown(raw)
  end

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

  private

  def strip_insee_for_assistant_display(text)
    return "" if text.blank?

    t = text.dup
    ASSISTANT_INSEE_STRIP.each { |re| t.gsub!(re, "") }
    t = t.lines.map(&:rstrip).join("\n")
    t.gsub(/\n{3,}/, "\n\n")
  end
end
