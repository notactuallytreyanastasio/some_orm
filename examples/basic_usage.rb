require_relative '../lib/some_orm'

# Example 1: Basic query
query = SomeORM.from('users')
  .select('id', 'name', 'email')
  .where('age > 18')
  .order_by('created_at', direction: :desc)
  .limit(10)

puts "Example 1: Basic query"
puts query.to_sql
puts

# Example 2: Using comparison helpers
query2 = SomeORM.from('products')
  .select('name', 'price')
  .where(query.gt('price', 100))
  .where(query.lt('price', 500))
  .order_by('price', direction: :asc)

puts "Example 2: Comparison operators"
puts query2.to_sql
puts

# Example 3: GROUP BY with aggregates
query3 = SomeORM.from('orders')
  .select('user_id', 'COUNT(*) as order_count', 'SUM(total) as total_spent')
  .group_by('user_id')
  .order_by('total_spent', direction: :desc)
  .limit(5)

puts "Example 3: GROUP BY with aggregates"
puts query3.to_sql
puts

# Example 4: Schema-based queries
class User < SomeORM::Schema
  table_name 'users'
end

query4 = User.from
  .select('name', 'email')
  .where('active = TRUE')
  .order_by('name', direction: :asc)

puts "Example 4: Schema-based query"
puts query4.to_sql
puts

# Example 5: Composable queries (Ecto-style)
base_query = SomeORM.from('posts')
  .where('published = TRUE')

recent_posts = base_query
  .order_by('created_at', direction: :desc)
  .limit(10)

popular_posts = base_query
  .where('view_count > 1000')
  .order_by('view_count', direction: :desc)
  .limit(10)

puts "Example 5: Composable queries"
puts "Recent posts:"
puts recent_posts.to_sql
puts
puts "Popular posts:"
puts popular_posts.to_sql
