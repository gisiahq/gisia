# frozen_string_literal: true

module Diffs
  module HighlightContents
    private

    def highlight_contents(file_path, contents)
      return [] if contents.empty?

      text = "#{contents.join("\n")}\n"
      language = Rouge::Lexer.guess(filename: file_path.to_s, source: text) { |lexers| lexers.min_by(&:tag) }.tag
      highlighted = Gitlab::Highlight.new(nil, text, language: language).highlight(text, used_on: :diff).lines.map(&:chomp)

      highlighted.size == contents.size ? highlighted : contents.map { |content| ERB::Util.html_escape(content) }
    end
  end
end
