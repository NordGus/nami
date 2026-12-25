require "test_helper"
require Rails.root.join("lib/rubocop/cop/nami/semantic_tailwind_tokens")

class SemanticTailwindTokensTest < ActiveSupport::TestCase
  test "ERB views use semantic Tailwind tokens without hardcoded palette colors or dark: prefixes" do
    pattern = RuboCop::Cop::Nami::SemanticTailwindTokens::FORBIDDEN_CLASS_PATTERN
    offenses = []

    Dir.glob(Rails.root.join("app/views/**/*.erb")).sort.each do |path|
      relative_path = Pathname.new(path).relative_path_from(Rails.root)

      File.readlines(path, chomp: true).each_with_index do |line, index|
        line.scan(pattern) do |match|
          offenses << "#{relative_path}:#{index + 1}: #{match.first}"
        end
      end
    end

    assert_empty offenses, "Found forbidden Tailwind classes (use semantic tokens from theme.css per ADR-0003):\n#{offenses.join("\n")}"
  end

  test "custom cop pattern catches hardcoded palette colors and dark: prefixes while allowing semantic tokens" do
    pattern = RuboCop::Cop::Nami::SemanticTailwindTokens::FORBIDDEN_CLASS_PATTERN

    assert_match pattern, 'class="bg-blue-600 text-white"'
    assert_match pattern, 'class="text-gray-500/80 border-red-200"'
    assert_match pattern, 'class="dark:bg-card"'
    refute_match pattern, 'class="bg-background text-foreground border-border bg-primary text-destructive"'
  end

  test "shared head loads lexxy stylesheet before app stylesheet" do
    head_source = Rails.root.join("app/views/shared/_head.html.erb").read
    lexxy_index = head_source.index('stylesheet_link_tag "lexxy"')
    app_index = head_source.index("stylesheet_link_tag :app")

    assert_not_nil lexxy_index, "Expected shared/_head.html.erb to include lexxy stylesheet"
    assert_not_nil app_index, "Expected shared/_head.html.erb to include :app stylesheet"
    assert_operator lexxy_index, :<, app_index, "Expected lexxy stylesheet to load before :app stylesheet"
  end
end
