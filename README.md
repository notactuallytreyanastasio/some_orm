# SomeORM

A basic ORM for Ruby inspired by Elixir's Ecto, focusing on composable, immutable queries.

## Features

- **Composable queries**: Chain methods to build complex SQL queries
- **Immutable**: Each method returns a new query object
- **Ecto-inspired API**: Familiar syntax if you know Ecto
- **Basic SQL operations**: SELECT, WHERE, FROM, comparison operators, GROUP BY, ORDER BY, LIMIT

## Installation

```ruby
require_relative 'lib/some_orm'
```

## Usage

### Basic Query

```ruby
query = SomeORM.from('users')
  .select('id', 'name', 'email')
  .where('age > 18')
  .order_by('created_at', direction: :desc)
  .limit(10)

puts query.to_sql
# => SELECT id, name, email FROM users WHERE age > 18 ORDER BY created_at DESC LIMIT 10
```

### Comparison Operators

```ruby
query = SomeORM.from('products')
  .select('name', 'price')
  .where(query.gt('price', 100))    # price > 100
  .where(query.lt('price', 500))    # price < 500
  .order_by('price', direction: :asc)

puts query.to_sql
# => SELECT name, price FROM products WHERE price > 100 AND price < 500 ORDER BY price ASC
```

Available comparison methods:
- `eq(field, value)` - equals (=)
- `gt(field, value)` - greater than (>)
- `lt(field, value)` - less than (<)
- `gte(field, value)` - greater than or equal (>=)
- `lte(field, value)` - less than or equal (<=)

### GROUP BY

```ruby
query = SomeORM.from('orders')
  .select('user_id', 'COUNT(*) as order_count', 'SUM(total) as total_spent')
  .group_by('user_id')
  .order_by('total_spent', direction: :desc)
  .limit(5)

puts query.to_sql
# => SELECT user_id, COUNT(*) as order_count, SUM(total) as total_spent FROM orders GROUP BY user_id ORDER BY total_spent DESC LIMIT 5
```

### Schema-based Queries

```ruby
class User < SomeORM::Schema
  table_name 'users'
end

query = User.from
  .select('name', 'email')
  .where('active = TRUE')
  .order_by('name', direction: :asc)

puts query.to_sql
# => SELECT name, email FROM users WHERE active = TRUE ORDER BY name ASC
```

### Composable Queries (Ecto-style)

Like Ecto, queries are immutable and composable:

```ruby
base_query = SomeORM.from('posts')
  .where('published = TRUE')

# Branch off to create different queries
recent_posts = base_query
  .order_by('created_at', direction: :desc)
  .limit(10)

popular_posts = base_query
  .where('view_count > 1000')
  .order_by('view_count', direction: :desc)
  .limit(10)

# base_query is unchanged
```

## API Reference

### SomeORM.from(table_name)

Start a new query for the given table.

### Query Methods

All methods return a new `Query` object (immutable):

- **select(*fields)** - Specify fields to select (default: `*`)
- **where(condition)** - Add a WHERE clause (multiple calls are AND-ed)
- **group_by(*fields)** - Add GROUP BY clause
- **order_by(field, direction: :asc|:desc)** - Add ORDER BY clause
- **limit(count)** - Add LIMIT clause
- **to_sql** - Generate the SQL string

### Comparison Helpers

- **eq(field, value)** - Generate `field = value`
- **gt(field, value)** - Generate `field > value`
- **lt(field, value)** - Generate `field < value`
- **gte(field, value)** - Generate `field >= value`
- **lte(field, value)** - Generate `field <= value`

## Examples

See `examples/basic_usage.rb` for more examples.

## Why Ecto-inspired?

Ecto's design principles:

1. **Immutability**: Queries don't mutate, they return new queries
2. **Composability**: Build complex queries from simple pieces
3. **Explicitness**: Clear, readable query construction
4. **Separation**: Queries are just data structures until you execute them

This ORM adopts the same philosophy, making it easy to build, compose, and reason about queries.

## Future Enhancements

- JOIN support
- Subqueries
- Database execution (currently just SQL generation)
- Validations and changesets (Ecto-style)
- Migrations
- Associations
