# frozen_string_literal: true

class EpicsFinder
  include Filterable

  private

  def base_scope
    project.epics_visible_to(current_user)
  end
end
