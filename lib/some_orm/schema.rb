module SomeORM
  class Schema
    class << self
      def table_name(name = nil)
        if name
          @table_name = name
        else
          @table_name
        end
      end

      def from
        Query.new(table_name)
      end
    end
  end
end
