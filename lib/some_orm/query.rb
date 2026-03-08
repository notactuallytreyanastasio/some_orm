module SomeORM
  class Query
    attr_reader :table, :select_fields, :where_conditions, :order_clauses,
                :group_fields, :limit_value

    def initialize(table_name)
      @table = table_name
      @select_fields = []
      @where_conditions = []
      @order_clauses = []
      @group_fields = []
      @limit_value = nil
    end

    # SELECT fields
    def select(*fields)
      new_query = clone_query
      new_query.instance_variable_set(:@select_fields, fields.flatten)
      new_query
    end

    # WHERE conditions
    def where(conditions)
      new_query = clone_query
      new_query.instance_variable_get(:@where_conditions) << conditions
      new_query
    end

    # Comparison operators
    def eq(field, value)
      "#{field} = #{quote_value(value)}"
    end

    def gt(field, value)
      "#{field} > #{quote_value(value)}"
    end

    def lt(field, value)
      "#{field} < #{quote_value(value)}"
    end

    def gte(field, value)
      "#{field} >= #{quote_value(value)}"
    end

    def lte(field, value)
      "#{field} <= #{quote_value(value)}"
    end

    # GROUP BY
    def group_by(*fields)
      new_query = clone_query
      new_query.instance_variable_set(:@group_fields, fields.flatten)
      new_query
    end

    # ORDER BY
    def order_by(field, direction: :asc)
      new_query = clone_query
      new_query.instance_variable_get(:@order_clauses) << { field: field, direction: direction }
      new_query
    end

    # LIMIT
    def limit(count)
      new_query = clone_query
      new_query.instance_variable_set(:@limit_value, count)
      new_query
    end

    # Build the SQL query
    def to_sql
      sql_parts = []

      # SELECT
      if select_fields.empty?
        sql_parts << "SELECT *"
      else
        sql_parts << "SELECT #{select_fields.join(', ')}"
      end

      # FROM
      sql_parts << "FROM #{table}"

      # WHERE
      unless where_conditions.empty?
        sql_parts << "WHERE #{where_conditions.join(' AND ')}"
      end

      # GROUP BY
      unless group_fields.empty?
        sql_parts << "GROUP BY #{group_fields.join(', ')}"
      end

      # ORDER BY
      unless order_clauses.empty?
        order_parts = order_clauses.map do |clause|
          "#{clause[:field]} #{clause[:direction].to_s.upcase}"
        end
        sql_parts << "ORDER BY #{order_parts.join(', ')}"
      end

      # LIMIT
      if limit_value
        sql_parts << "LIMIT #{limit_value}"
      end

      sql_parts.join(' ')
    end

    private

    def clone_query
      new_query = self.class.new(@table)
      new_query.instance_variable_set(:@select_fields, @select_fields.dup)
      new_query.instance_variable_set(:@where_conditions, @where_conditions.dup)
      new_query.instance_variable_set(:@order_clauses, @order_clauses.dup)
      new_query.instance_variable_set(:@group_fields, @group_fields.dup)
      new_query.instance_variable_set(:@limit_value, @limit_value)
      new_query
    end

    def quote_value(value)
      case value
      when String
        "'#{value.gsub("'", "''")}'"
      when nil
        'NULL'
      when true
        'TRUE'
      when false
        'FALSE'
      else
        value.to_s
      end
    end
  end
end
