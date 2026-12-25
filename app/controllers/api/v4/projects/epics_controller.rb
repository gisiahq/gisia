# frozen_string_literal: true

module API
  module V4
    module Projects
      class EpicsController < ::API::V4::ProjectBaseController
        include API::V4::IssueFilterable
        include ::Projects::IssueAuthorizable
        include ::Projects::SetsUpdatedBy

        before_action :find_epic!, only: [:show, :update, :destroy]
        before_action :authorize_read_issues!, only: [:index]
        before_action :authorize_create_issue!, only: [:create]
        before_action :authorize_read_issuable!, only: [:show]
        before_action :authorize_update_issuable!, only: [:update]
        before_action :authorize_destroy_issuable!, only: [:destroy]
        before_action :set_notification_author, only: [:update]
        before_action :set_updated_by, only: [:update]

        def index
          order_column = params[:state] == 'closed' ? { closed_at: :desc } : { created_at: :desc }
          @epics = paginate(apply_filters(@project.epics_visible_to(current_user)).order(order_column))
        end

        def show; end

        def create
          @epic = @project.namespace.epics.build(create_params)
          @epic.author = current_user
          @epic.notification_author = current_user
          @epic.activity_author = current_user

          if @epic.save
            handle_assignees(@epic, params[:assignee_ids])
            render :show, status: :created
          else
            render json: { message: @epic.errors.full_messages }, status: :unprocessable_entity
          end
        end

        def update
          handle_state_event
          handle_add_labels
          handle_remove_labels

          attrs = update_params
          attrs[:assignee_ids] = Array(params[:assignee_ids]) if params.key?(:assignee_ids)

          if @epic.update(attrs)
            render :show
          else
            render json: { message: @epic.errors.full_messages }, status: :unprocessable_entity
          end
        end

        def destroy
          @epic.destroy
          head :no_content
        end

        private

        def set_notification_author
          @epic.notification_author = current_user
          @epic.activity_author = current_user
        end

        def handle_assignees(epic, assignee_ids)
          return unless assignee_ids

          epic.assignees = User.where(id: Array(assignee_ids))
        end

        def issuable_resource
          @epic
        end

        def find_epic!
          @epic = @project.namespace.epics.find_by(iid: params[:epic_iid])
          return not_found! unless @epic

          not_found! if @epic.confidential? && !can?(current_user, :read_issue, @epic)
        end

        def handle_add_labels
          return if params[:add_label_ids].blank?

          new_ids = label_scope.where(id: Array(params[:add_label_ids])).pluck(:id)
          @epic.label_ids = @epic.label_ids | new_ids
        end

        def handle_remove_labels
          return if params[:remove_label_ids].blank?

          remove_ids = Array(params[:remove_label_ids]).map(&:to_i)
          @epic.label_ids = @epic.label_ids - remove_ids
        end

        def label_scope
          Label.where(namespace_id: @project.namespace_id)
        end

        def handle_state_event
          case params[:state_event]
          when 'close'
            @epic.close!(current_user) unless @epic.closed?
          when 'reopen'
            @epic.reopen! unless @epic.opened?
          end
        end

        def create_params
          params.permit(:title, :description, :due_date, :confidential).compact
        end

        def update_params
          params.permit(:title, :description, :due_date, :confidential).compact
        end
      end
    end
  end
end
