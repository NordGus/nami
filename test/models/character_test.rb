require "test_helper"

class CharacterTest < ActiveSupport::TestCase
  test "find_active_human_by_username returns active human matching username" do
    adventurer = characters(:adventurer)
    assign_username(adventurer, "adventurer@example.com")

    assert_equal adventurer, Character.find_active_human_by_username("adventurer@example.com")
    assert_nil Character.find_active_human_by_username("unknown@example.com")
    assert_nil Character.find_active_human_by_username("")
    assert_nil Character.find_active_human_by_username(nil)
  end

  test "find_active_human_by_username ignores deleted humans" do
    adventurer = characters(:adventurer)
    assign_username(adventurer, "adventurer@example.com")
    adventurer.update!(deleted_at: Time.current)

    assert_nil Character.find_active_human_by_username("adventurer@example.com")
  end
end
