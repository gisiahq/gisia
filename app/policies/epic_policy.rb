# frozen_string_literal: true

# ======================================================
# Contains code from GitLab FOSS (MIT Licensed)
# Copyright (c) GitLab Inc.
# See .licenses/Gisia/others/gitlab-foss.dep.yml for full license
#
# Modifications and additions copyright (c) 2025-present Liuming Tan
# Licensed under AGPLv3 - see LICENSE file in this repository
# ======================================================

class EpicPolicy < IssuablePolicy
  desc "User can read confidential epics"
  condition(:can_read_confidential) do
    @user && (@user.admin? || can?(:read_confidential_issues) || assignee_or_author?)
  end

  desc "Epic is confidential"
  condition(:confidential, scope: :subject) { @subject.confidential? }

  rule { confidential & ~can_read_confidential }.policy do
    prevent :read_issue
    prevent :create_issue
    prevent :update_issue
    prevent :admin_issue
    prevent :destroy_issue
    prevent :read_work_item
    prevent :create_work_item
    prevent :update_work_item
    prevent :admin_work_item
    prevent :destroy_work_item
    prevent :read_issue_iid
  end
end
