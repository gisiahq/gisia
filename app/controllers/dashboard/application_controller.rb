# frozen_string_literal: true

class Dashboard::ApplicationController < ApplicationController
  layout 'dashboard'

  private

  def order_pinned_first(relation)
    table = relation.klass.table_name

    relation
      .select("#{table}.*, namespace_pins.id AS pin_id")
      .joins(
        "LEFT JOIN namespace_pins
           ON namespace_pins.namespace_id = #{table}.namespace_id
          AND namespace_pins.user_id = #{current_user.id}"
      )
      .order(Arel.sql("pin_id ASC NULLS LAST, #{table}.namespace_id DESC"))
  end

  def project_filter_params
    @project_filter_params ||= params
      .permit(q: %i[name_or_description_i_cont namespace_visibility_level_eq s])
      .fetch(:q, nil).to_h.compact_blank
  end

  def filtered_projects(relation)
    search = relation.ransack(project_filter_params)
    search.sorts = 'last_activity_at desc' if search.sorts.empty?

    projects = search.result.preload(namespace: { parent: :route })

    # Ransack's sort is already on the relation; keep pinned projects ahead of it.
    order_pinned_first(projects).reorder(Arel.sql('pin_id ASC NULLS LAST'), *projects.order_values)
  end
end
