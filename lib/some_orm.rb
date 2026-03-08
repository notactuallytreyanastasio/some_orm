require_relative 'some_orm/query'
require_relative 'some_orm/schema'

module SomeORM
  class << self
    def from(table_name)
      Query.new(table_name)
    end
  end
end
