# frozen_string_literal: true

# ======================================================
# Contains code from GitLab FOSS (MIT Licensed)
# Copyright (c) GitLab Inc.
# See .licenses/Gisia/others/gitlab-foss.dep.yml for full license
# ======================================================

module Gitlab
  module Patch
    module RedisStoreFactory
      def create
        # rubocop:disable Gitlab/ModuleWithInstanceVariables -- patched code references @options in redis-store
        opt = @options
        # rubocop:enable Gitlab/ModuleWithInstanceVariables
        return Gitlab::Redis::ClusterStore.new(opt) if opt[:nodes]

        super
      end
    end
  end
end
