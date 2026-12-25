class ControlPanel::BaseController < ApplicationController
  before_action :only_dungeon_master_has_access

  private

  def only_dungeon_master_has_access
    unless Current.character.dungeon_master?
      redirect_to root_url
    end
  end
end
