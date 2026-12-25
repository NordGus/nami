# frozen_string_literal: true

require "rubocop"

module RuboCop
  module Cop
    module Nami
      # Enforces ADR-0003: use semantic Tailwind tokens from app/assets/tailwind/theme.css
      # instead of hardcoded palette utilities (e.g., `bg-blue-600`, `text-gray-500`)
      # or manual `dark:` variant prefixes.
      class SemanticTailwindTokens < Base
        COLOR_UTILITY_PREFIXES = %w[
          bg text border ring outline fill stroke from via to
          divide placeholder accent caret decoration shadow
        ].freeze

        PALETTE_COLORS = %w[
          slate gray zinc neutral stone
          red orange amber yellow lime green emerald teal cyan sky
          blue indigo violet purple fuchsia pink rose
        ].freeze

        FORBIDDEN_CLASS_PATTERN = /
          (?:^|[\s"'`:])
          (
            dark:[a-zA-Z0-9_-]+
            |
            (?:#{COLOR_UTILITY_PREFIXES.join("|")})-(?:#{PALETTE_COLORS.join("|")})-\d{2,3}(?:\/\d+)?
          )
        /x

        MSG = "Use semantic Tailwind tokens from app/assets/tailwind/theme.css instead of `%<match>s` (see ADR-0003)."

        def on_str(node)
          return if node.heredoc?

          check_text(node, node.value)
        end

        def on_dstr(node)
          node.child_nodes.each do |child|
            check_text(child, child.value) if child.str_type?
          end
        end

        private
          def check_text(node, text)
            text.scan(FORBIDDEN_CLASS_PATTERN) do |match|
              add_offense(node, message: format(MSG, match: match.first))
            end
          end
      end
    end
  end
end
