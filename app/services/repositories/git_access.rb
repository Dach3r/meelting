module Repositories
  class GitAccess
    def self.call(username:, slug:, user:, push:)
      owner = User.find_by(username: username)
      return unless owner

      scope = owner.repositories.active
      return scope.find_by(slug: slug) if owner == user
      return if push

      scope.visibility_public.find_by(slug: slug)
    end
  end
end
