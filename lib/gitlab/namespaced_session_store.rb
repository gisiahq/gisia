# frozen_string_literal: true

# ======================================================
# Contains code from GitLab FOSS (MIT Licensed)
# Copyright (c) GitLab Inc.
# See .licenses/Gisia/others/gitlab-foss.dep.yml for full license
# ======================================================

module Gitlab
  class NamespacedSessionStore
    include Enumerable

    def initialize(key, session = Session.current)
      @namespace_key = key
      @session = session
    end

    def initiated?
      !session.nil?
    end

    def each(&block)
      return unless session

      (session[@namespace_key] || {}).each(&block)
    end

    def [](key)
      return unless session

      session[@namespace_key]&.fetch(key, nil)
    end

    def []=(key, value)
      return unless session

      session[@namespace_key] ||= {}
      session[@namespace_key][key] = value
    end

    private

    attr_reader :session
  end
end
