require 'minitest/autorun'
require_relative '../lib/some_orm'

class QueryTest < Minitest::Test
  def test_basic_select
    query = SomeORM.from('users')
      .select('id', 'name')

    assert_equal 'SELECT id, name FROM users', query.to_sql
  end

  def test_select_all
    query = SomeORM.from('users')

    assert_equal 'SELECT * FROM users', query.to_sql
  end

  def test_where_clause
    query = SomeORM.from('users')
      .where('age > 18')

    assert_equal 'SELECT * FROM users WHERE age > 18', query.to_sql
  end

  def test_multiple_where_clauses
    query = SomeORM.from('users')
      .where('age > 18')
      .where("status = 'active'")

    assert_equal "SELECT * FROM users WHERE age > 18 AND status = 'active'", query.to_sql
  end

  def test_comparison_operators
    query = SomeORM.from('products')

    assert_equal 'price > 100', query.gt('price', 100)
    assert_equal 'price < 100', query.lt('price', 100)
    assert_equal "name = 'test'", query.eq('name', 'test')
    assert_equal 'price >= 100', query.gte('price', 100)
    assert_equal 'price <= 100', query.lte('price', 100)
  end

  def test_order_by_asc
    query = SomeORM.from('users')
      .order_by('created_at', direction: :asc)

    assert_equal 'SELECT * FROM users ORDER BY created_at ASC', query.to_sql
  end

  def test_order_by_desc
    query = SomeORM.from('users')
      .order_by('created_at', direction: :desc)

    assert_equal 'SELECT * FROM users ORDER BY created_at DESC', query.to_sql
  end

  def test_multiple_order_by
    query = SomeORM.from('users')
      .order_by('name', direction: :asc)
      .order_by('created_at', direction: :desc)

    assert_equal 'SELECT * FROM users ORDER BY name ASC, created_at DESC', query.to_sql
  end

  def test_group_by
    query = SomeORM.from('orders')
      .select('user_id', 'COUNT(*) as count')
      .group_by('user_id')

    assert_equal 'SELECT user_id, COUNT(*) as count FROM orders GROUP BY user_id', query.to_sql
  end

  def test_limit
    query = SomeORM.from('users')
      .limit(10)

    assert_equal 'SELECT * FROM users LIMIT 10', query.to_sql
  end

  def test_complex_query
    query = SomeORM.from('users')
      .select('id', 'name', 'email')
      .where('age > 18')
      .where("status = 'active'")
      .group_by('country')
      .order_by('created_at', direction: :desc)
      .limit(20)

    expected = "SELECT id, name, email FROM users WHERE age > 18 AND status = 'active' GROUP BY country ORDER BY created_at DESC LIMIT 20"
    assert_equal expected, query.to_sql
  end

  def test_immutability
    base_query = SomeORM.from('users')

    query1 = base_query.where('age > 18')
    query2 = base_query.where('age > 21')

    assert_equal 'SELECT * FROM users WHERE age > 18', query1.to_sql
    assert_equal 'SELECT * FROM users WHERE age > 21', query2.to_sql
    assert_equal 'SELECT * FROM users', base_query.to_sql
  end

  def test_composability
    base_query = SomeORM.from('posts')
      .where('published = TRUE')

    recent_posts = base_query
      .order_by('created_at', direction: :desc)
      .limit(10)

    popular_posts = base_query
      .order_by('view_count', direction: :desc)
      .limit(10)

    assert_equal 'SELECT * FROM posts WHERE published = TRUE ORDER BY created_at DESC LIMIT 10',
                 recent_posts.to_sql
    assert_equal 'SELECT * FROM posts WHERE published = TRUE ORDER BY view_count DESC LIMIT 10',
                 popular_posts.to_sql
  end

  def test_schema_based_query
    user_class = Class.new(SomeORM::Schema) do
      table_name 'users'
    end

    query = user_class.from
      .select('name')
      .where('active = TRUE')

    assert_equal 'SELECT name FROM users WHERE active = TRUE', query.to_sql
  end

  def test_string_escaping
    query = SomeORM.from('users')

    assert_equal "'test'", query.send(:quote_value, 'test')
    assert_equal "'test''s'", query.send(:quote_value, "test's")
  end

  def test_null_handling
    query = SomeORM.from('users')

    assert_equal 'NULL', query.send(:quote_value, nil)
  end

  def test_boolean_handling
    query = SomeORM.from('users')

    assert_equal 'TRUE', query.send(:quote_value, true)
    assert_equal 'FALSE', query.send(:quote_value, false)
  end

  def test_numeric_handling
    query = SomeORM.from('users')

    assert_equal '42', query.send(:quote_value, 42)
    assert_equal '3.14', query.send(:quote_value, 3.14)
  end
end
