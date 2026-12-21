class Character::Human::OnAuthenticatedJob < ApplicationJob
  queue_as :default

  def perform(character, authenticated_at)
    return :authentication_failed if character.nil? || authenticated_at.nil?
    return :non_human_character unless character.human?

    character.password.update!(last_used_at: authenticated_at)

    :authentication_successful
  end
end
