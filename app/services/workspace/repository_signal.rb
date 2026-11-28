module Workspace
  RepositorySignal = Data.define(:key, :tone, :count) do
    def initialize(count: nil, **attributes)
      super(count: count, **attributes)
    end
  end
end
