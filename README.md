# SomeORM

A basic ORM for Ruby inspired by Elixir's Ecto, focusing on composable, immutable queries.

## Table of Contents

- [Features](#features)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Core Concepts](#core-concepts)
- [Usage Guide](#usage-guide)
  - [Basic Queries](#basic-queries)
  - [SELECT Clause](#select-clause)
  - [WHERE Clause](#where-clause)
  - [Comparison Operators](#comparison-operators)
  - [ORDER BY Clause](#order-by-clause)
  - [GROUP BY Clause](#group-by-clause)
  - [LIMIT Clause](#limit-clause)
  - [Schema-based Queries](#schema-based-queries)
  - [Composable Queries](#composable-queries)
- [API Reference](#api-reference)
- [Testing](#testing)
- [Design Philosophy](#design-philosophy)
- [Gotchas and Edge Cases](#gotchas-and-edge-cases)
- [Future Enhancements](#future-enhancements)

## Features

- **Composable queries**: Chain methods to build complex SQL queries
- **Immutable**: Each method returns a new query object
- **Ecto-inspired API**: Familiar syntax if you know Ecto
- **Type-safe value quoting**: Automatic escaping for strings, handling of NULL, booleans, and numbers
- **Basic SQL operations**: SELECT, WHERE, FROM, comparison operators, GROUP BY, ORDER BY, LIMIT
- **No database dependencies**: Pure SQL generation (execution layer can be added separately)

## Installation

Clone the repository and require the main file:

```ruby
require_relative 'lib/some_orm'
```

Or if you package this as a gem, add to your Gemfile:

```ruby
gem 'some_orm'
```

**Requirements**: Ruby 2.7+ (may work on earlier versions but untested)

## Quick Start

```ruby
require_relative 'lib/some_orm'

# Build a query
query = SomeORM.from('users')
  .select('id', 'name', 'email')
  .where('age > 18')
  .where("status = 'active'")
  .order_by('created_at', direction: :desc)
  .limit(10)

# Generate SQL
puts query.to_sql
# => SELECT id, name, email FROM users WHERE age > 18 AND status = 'active' ORDER BY created_at DESC LIMIT 10
```

## Core Concepts

### Immutability

Every query method returns a **new** `Query` object. The original query is never modified:

```ruby
base = SomeORM.from('users')
with_where = base.where('age > 18')

base.to_sql       # => "SELECT * FROM users"
with_where.to_sql # => "SELECT * FROM users WHERE age > 18"
```

### Composability

Queries can be built incrementally and branched:

```ruby
base = SomeORM.from('users').where("status = 'active'")

admins = base.where("role = 'admin'")
recent_users = base.order_by('created_at', direction: :desc).limit(10)

# base is unchanged and can be reused
```

### Explicitness

No magic, no hidden behavior. What you write is what you get:

```ruby
# This query:
SomeORM.from('users').select('name').where('id = 1')

# Generates exactly this SQL:
"SELECT name FROM users WHERE id = 1"
```

## Usage Guide

### Basic Queries

Start every query with `SomeORM.from(table_name)`:

```ruby
# Select all from a table
SomeORM.from('users').to_sql
# => "SELECT * FROM users"

# Add conditions
SomeORM.from('products')
  .where('price > 100')
  .to_sql
# => "SELECT * FROM products WHERE price > 100"
```

### SELECT Clause

Specify which fields to retrieve:

```ruby
# Select all fields (default)
SomeORM.from('users').to_sql
# => "SELECT * FROM users"

# Select specific fields
SomeORM.from('users')
  .select('id', 'name', 'email')
  .to_sql
# => "SELECT id, name, email FROM users"

# Select with expressions
SomeORM.from('orders')
  .select('id', 'total', 'total * 1.1 as total_with_tax')
  .to_sql
# => "SELECT id, total, total * 1.1 as total_with_tax FROM orders"

# Select with aggregates
SomeORM.from('users')
  .select('COUNT(*) as user_count')
  .to_sql
# => "SELECT COUNT(*) as user_count FROM users"
```

**Note**: Calling `.select()` multiple times replaces the previous selection (immutably):

```ruby
query = SomeORM.from('users')
  .select('id', 'name')
  .select('email')  # This replaces the previous select

query.to_sql
# => "SELECT email FROM users"
```

### WHERE Clause

Add filtering conditions:

```ruby
# Single condition
SomeORM.from('users')
  .where('age > 18')
  .to_sql
# => "SELECT * FROM users WHERE age > 18"

# Multiple conditions (AND-ed together)
SomeORM.from('users')
  .where('age > 18')
  .where("status = 'active'")
  .where("country = 'US'")
  .to_sql
# => "SELECT * FROM users WHERE age > 18 AND status = 'active' AND country = 'US'"

# Complex conditions
SomeORM.from('products')
  .where("(category = 'electronics' OR category = 'computers')")
  .where('price < 1000')
  .to_sql
# => "SELECT * FROM products WHERE (category = 'electronics' OR category = 'computers') AND price < 1000"
```

### Comparison Operators

Use helper methods for type-safe comparisons:

```ruby
query = SomeORM.from('products')

# Greater than
query.where(query.gt('price', 100)).to_sql
# => "SELECT * FROM products WHERE price > 100"

# Less than
query.where(query.lt('stock', 10)).to_sql
# => "SELECT * FROM products WHERE stock < 10"

# Equal to
query.where(query.eq('category', 'electronics')).to_sql
# => "SELECT * FROM products WHERE category = 'electronics'"

# Greater than or equal
query.where(query.gte('rating', 4)).to_sql
# => "SELECT * FROM products WHERE rating >= 4"

# Less than or equal
query.where(query.lte('weight', 5.5)).to_sql
# => "SELECT * FROM products WHERE weight <= 5.5"
```

**Combining operators**:

```ruby
query = SomeORM.from('products')
  .where(query.gt('price', 100))
  .where(query.lt('price', 500))
  .where(query.eq('available', true))

query.to_sql
# => "SELECT * FROM products WHERE price > 100 AND price < 500 AND available = TRUE"
```

**Automatic value quoting**:

```ruby
query = SomeORM.from('users')

# Strings are quoted and escaped
query.eq('name', "O'Brien")
# => "name = 'O''Brien'"

# Numbers are not quoted
query.eq('age', 25)
# => "age = 25"

# Booleans become TRUE/FALSE
query.eq('active', true)
# => "active = TRUE"

# NULL handling
query.eq('deleted_at', nil)
# => "deleted_at = NULL"
```

### ORDER BY Clause

Sort results:

```ruby
# Single field, ascending (default)
SomeORM.from('users')
  .order_by('name', direction: :asc)
  .to_sql
# => "SELECT * FROM users ORDER BY name ASC"

# Single field, descending
SomeORM.from('users')
  .order_by('created_at', direction: :desc)
  .to_sql
# => "SELECT * FROM users ORDER BY created_at DESC"

# Multiple fields
SomeORM.from('users')
  .order_by('country', direction: :asc)
  .order_by('city', direction: :asc)
  .order_by('name', direction: :asc)
  .to_sql
# => "SELECT * FROM users ORDER BY country ASC, city ASC, name ASC"

# Mixed directions
SomeORM.from('products')
  .order_by('category', direction: :asc)
  .order_by('price', direction: :desc)
  .to_sql
# => "SELECT * FROM products ORDER BY category ASC, price DESC"
```

### GROUP BY Clause

Group results for aggregation:

```ruby
# Simple grouping
SomeORM.from('orders')
  .select('user_id', 'COUNT(*) as order_count')
  .group_by('user_id')
  .to_sql
# => "SELECT user_id, COUNT(*) as order_count FROM orders GROUP BY user_id"

# Multiple fields
SomeORM.from('sales')
  .select('region', 'product_category', 'SUM(amount) as total_sales')
  .group_by('region', 'product_category')
  .to_sql
# => "SELECT region, product_category, SUM(amount) as total_sales FROM sales GROUP BY region, product_category"

# With aggregates and ordering
SomeORM.from('orders')
  .select('user_id', 'COUNT(*) as order_count', 'SUM(total) as total_spent')
  .group_by('user_id')
  .order_by('total_spent', direction: :desc)
  .limit(10)
  .to_sql
# => "SELECT user_id, COUNT(*) as order_count, SUM(total) as total_spent FROM orders GROUP BY user_id ORDER BY total_spent DESC LIMIT 10"
```

### LIMIT Clause

Restrict the number of results:

```ruby
# Basic limit
SomeORM.from('users')
  .limit(10)
  .to_sql
# => "SELECT * FROM users LIMIT 10"

# With other clauses
SomeORM.from('products')
  .where('in_stock = TRUE')
  .order_by('created_at', direction: :desc)
  .limit(5)
  .to_sql
# => "SELECT * FROM products WHERE in_stock = TRUE ORDER BY created_at DESC LIMIT 5"
```

### Schema-based Queries

Define schemas for table-specific query builders:

```ruby
class User < SomeORM::Schema
  table_name 'users'
end

class Product < SomeORM::Schema
  table_name 'products'
end

# Use the schema to start queries
User.from
  .select('id', 'name')
  .where('active = TRUE')
  .to_sql
# => "SELECT id, name FROM users WHERE active = TRUE"

Product.from
  .where('price > 100')
  .order_by('price', direction: :asc)
  .to_sql
# => "SELECT * FROM products WHERE price > 100 ORDER BY price ASC"
```

**Benefits**:
- Encapsulation: Table name is defined once
- Discoverability: `User.from` is more intuitive than `SomeORM.from('users')`
- Extension point: Add custom methods to schema classes later

### Composable Queries

Build reusable query fragments:

```ruby
# Define a base query
base_posts = SomeORM.from('posts')
  .where('published = TRUE')
  .where('deleted_at IS NULL')

# Branch off for different use cases
recent_posts = base_posts
  .order_by('created_at', direction: :desc)
  .limit(10)

popular_posts = base_posts
  .where('view_count > 1000')
  .order_by('view_count', direction: :desc)
  .limit(10)

featured_posts = base_posts
  .where('featured = TRUE')
  .order_by('featured_at', direction: :desc)

# base_posts is unchanged and can be reused
base_posts.to_sql
# => "SELECT * FROM posts WHERE published = TRUE AND deleted_at IS NULL"

recent_posts.to_sql
# => "SELECT * FROM posts WHERE published = TRUE AND deleted_at IS NULL ORDER BY created_at DESC LIMIT 10"
```

**Real-world example**: Reusable filters

```ruby
def active_users
  SomeORM.from('users')
    .where("status = 'active'")
    .where('deleted_at IS NULL')
end

def admin_users(base_query)
  base_query.where("role = 'admin'")
end

def recent_users(base_query, days = 7)
  base_query.where("created_at > NOW() - INTERVAL '#{days} days'")
end

# Compose filters
active_users.to_sql
# => "SELECT * FROM users WHERE status = 'active' AND deleted_at IS NULL"

admin_users(active_users).to_sql
# => "SELECT * FROM users WHERE status = 'active' AND deleted_at IS NULL AND role = 'admin'"

recent_users(active_users, 30).to_sql
# => "SELECT * FROM users WHERE status = 'active' AND deleted_at IS NULL AND created_at > NOW() - INTERVAL '30 days'"
```

## API Reference

### Module Methods

#### `SomeORM.from(table_name)`

Create a new query for the specified table.

**Parameters**:
- `table_name` (String): Name of the database table

**Returns**: `SomeORM::Query` instance

**Example**:
```ruby
SomeORM.from('users')
```

### Query Instance Methods

All methods return a new `Query` object (immutable).

#### `#select(*fields)`

Specify fields to select.

**Parameters**:
- `*fields` (String): One or more field names or expressions

**Returns**: New `Query` object

**Default**: Selects all fields (`*`) if not specified

**Example**:
```ruby
query.select('id', 'name', 'email')
query.select('COUNT(*) as count')
```

#### `#where(condition)`

Add a WHERE clause condition.

**Parameters**:
- `condition` (String): SQL condition expression

**Returns**: New `Query` object

**Note**: Multiple calls are AND-ed together

**Example**:
```ruby
query.where('age > 18')
query.where("status = 'active'")
```

#### `#group_by(*fields)`

Add GROUP BY clause.

**Parameters**:
- `*fields` (String): One or more field names to group by

**Returns**: New `Query` object

**Example**:
```ruby
query.group_by('user_id')
query.group_by('region', 'category')
```

#### `#order_by(field, direction: :asc)`

Add ORDER BY clause.

**Parameters**:
- `field` (String): Field name to sort by
- `direction` (Symbol): `:asc` or `:desc` (default: `:asc`)

**Returns**: New `Query` object

**Note**: Multiple calls add additional sort fields

**Example**:
```ruby
query.order_by('created_at', direction: :desc)
query.order_by('name', direction: :asc)
```

#### `#limit(count)`

Add LIMIT clause.

**Parameters**:
- `count` (Integer): Maximum number of results

**Returns**: New `Query` object

**Example**:
```ruby
query.limit(10)
```

#### `#to_sql`

Generate the SQL query string.

**Returns**: String (SQL query)

**Example**:
```ruby
query.to_sql
# => "SELECT * FROM users WHERE age > 18 LIMIT 10"
```

### Comparison Helper Methods

These methods generate SQL comparison expressions with proper value quoting.

#### `#eq(field, value)`

Generate equality comparison.

**Returns**: String (`field = value`)

#### `#gt(field, value)`

Generate greater-than comparison.

**Returns**: String (`field > value`)

#### `#lt(field, value)`

Generate less-than comparison.

**Returns**: String (`field < value`)

#### `#gte(field, value)`

Generate greater-than-or-equal comparison.

**Returns**: String (`field >= value`)

#### `#lte(field, value)`

Generate less-than-or-equal comparison.

**Returns**: String (`field <= value`)

**Example**:
```ruby
query = SomeORM.from('products')
query.where(query.gt('price', 100))
query.where(query.lte('stock', 50))
```

### Schema Class Methods

#### `table_name(name = nil)`

Get or set the table name for a schema.

**Parameters**:
- `name` (String, optional): Table name to set

**Returns**: String (current table name) if called without argument

**Example**:
```ruby
class User < SomeORM::Schema
  table_name 'users'
end

User.table_name # => 'users'
```

#### `.from`

Create a new query for this schema's table.

**Returns**: `SomeORM::Query` instance

**Example**:
```ruby
User.from
# Equivalent to: SomeORM.from('users')
```

## Testing

Run the test suite:

```bash
ruby test/query_test.rb
```

**Test coverage**:
- 18 test cases covering all major functionality
- Tests for immutability, composability, and edge cases
- Value quoting tests (strings, numbers, booleans, NULL)
- Schema-based query tests

Run the examples:

```bash
ruby examples/basic_usage.rb
```

## Design Philosophy

### Why Ecto-inspired?

Ecto's design principles that we've adopted:

1. **Immutability**: Queries don't mutate; they return new queries
   - Makes reasoning about code easier
   - Enables safe query reuse
   - Prevents action-at-a-distance bugs

2. **Composability**: Build complex queries from simple pieces
   - Start with a base query
   - Layer on conditions incrementally
   - Branch to create variations

3. **Explicitness**: Clear, readable query construction
   - No hidden magic
   - SQL structure mirrors method calls
   - Easy to debug and understand

4. **Separation**: Queries are data structures, not side effects
   - Building a query doesn't execute it
   - Queries can be inspected, logged, or modified before execution
   - Easier to test

### Differences from ActiveRecord

| Feature | SomeORM | ActiveRecord |
|---------|---------|--------------|
| **Immutability** | Every method returns new query | Methods mutate query object |
| **Execution** | Explicit (not yet implemented) | Implicit on enumeration |
| **Scope** | Build from methods | Uses scopes and class methods |
| **Philosophy** | Data transformation | Object-relational mapping |

**Example comparison**:

```ruby
# ActiveRecord (mutable)
query = User.where(age: 18)
query.where(status: 'active')  # Mutates query
query.to_sql                   # Includes both conditions

# SomeORM (immutable)
query = SomeORM.from('users').where('age = 18')
query.where("status = 'active'")  # Returns new query, original unchanged
query.to_sql                      # Only has age condition
```

## Gotchas and Edge Cases

### 1. Comparison helpers need query context

```ruby
# ❌ This won't work:
query = SomeORM.from('products')
  .where(gt('price', 100))  # Error: undefined method `gt`

# ✅ Call on the query object:
query = SomeORM.from('products')
q = SomeORM.from('products')  # Create reference for helpers
query = q.where(q.gt('price', 100))

# ✅ Or use raw SQL:
query = SomeORM.from('products')
  .where('price > 100')
```

### 2. SELECT is replaced, not appended

```ruby
query = SomeORM.from('users')
  .select('id', 'name')
  .select('email')  # Replaces previous select

query.to_sql
# => "SELECT email FROM users"
# Not "SELECT id, name, email FROM users"
```

### 3. String escaping is automatic in helpers only

```ruby
# ✅ Automatic escaping:
q = SomeORM.from('users')
q.where(q.eq('name', "O'Brien"))
# => WHERE name = 'O''Brien'

# ⚠️ No escaping in raw WHERE:
SomeORM.from('users')
  .where("name = 'O'Brien'")
# => WHERE name = 'O'Brien'  (syntax error!)

# You must escape manually:
SomeORM.from('users')
  .where("name = 'O''Brien'")
```

### 4. ORDER BY direction is required explicitly

```ruby
# This uses default :asc
SomeORM.from('users')
  .order_by('name')
  .to_sql
# => "SELECT * FROM users ORDER BY name ASC"

# Be explicit for clarity
SomeORM.from('users')
  .order_by('name', direction: :desc)
```

### 5. No SQL injection protection for raw strings

```ruby
# ⚠️ Vulnerable to SQL injection:
user_input = params[:filter]
SomeORM.from('users')
  .where("name = #{user_input}")  # DON'T DO THIS

# ✅ Use comparison helpers with values:
SomeORM.from('users')
  .where(query.eq('name', user_input))  # Value is properly quoted
```

### 6. GROUP BY doesn't validate against SELECT

```ruby
# This will generate invalid SQL:
SomeORM.from('users')
  .select('name', 'COUNT(*) as count')
  .group_by('country')  # country not in SELECT
  .to_sql
# => "SELECT name, COUNT(*) as count FROM users GROUP BY country"
# Most databases will error: "country must appear in GROUP BY or aggregate"

# You're responsible for ensuring valid SQL
```

## Future Enhancements

Planned features for future versions:

- **JOIN support**: INNER, LEFT, RIGHT, FULL joins
- **Subqueries**: Use queries as values or FROM sources
- **Database execution**: Actually run queries against a database
  - Connection management
  - Result mapping
  - Transaction support
- **Validations**: Ecto-style changesets
- **Migrations**: Schema versioning and evolution
- **Associations**: `has_many`, `belongs_to`, etc.
- **Prepared statements**: Parameterized queries for safety and performance
- **Query debugging**: EXPLAIN support, query logging
- **Pagination**: `offset()` method, cursor-based pagination
- **Hooks and callbacks**: Before/after query execution
- **Database-specific dialects**: PostgreSQL, MySQL, SQLite optimizations

## Contributing

This is a learning project, but contributions are welcome!

**To contribute**:
1. Fork the repository
2. Create a feature branch
3. Add tests for your changes
4. Ensure all tests pass
5. Submit a pull request

**Development**:
```bash
# Run tests
ruby test/query_test.rb

# Run examples
ruby examples/basic_usage.rb

# Check code style (if using RuboCop)
rubocop
```

## Security Analysis

A comprehensive MITRE ATT&CK / CWE security analysis has been conducted on this library. See [`SECURITY_ANALYSIS.md`](SECURITY_ANALYSIS.md) for the full report.

**Overall Grade: F (CRITICAL — Unsafe for production)**
**CVSS Score: 9.8**

### Vulnerability Summary

| # | CWE | Attack Surface | CVSS | Description |
|---|-----|----------------|------|-------------|
| 1 | CWE-89 | Table name injection | 9.8 | `from("users; DROP TABLE users; --")` — no identifier validation |
| 2 | CWE-89 | SELECT field injection | 9.1 | `.select("(SELECT password FROM admin)")` — no field quoting |
| 3 | CWE-89 | WHERE raw SQL | 9.8 | `.where("id = #{user_input}")` — direct string interpolation |
| 4 | CWE-89 | Comparison field injection | 8.6 | `.eq("id) OR 1=1; --", 1)` — field name not validated |
| 5 | CWE-89 | GROUP BY injection | 8.1 | `.group_by("user_id; DROP TABLE")` — no quoting |
| 6 | CWE-89 | ORDER BY injection | 8.1 | `.order_by("id; DROP TABLE")` — no quoting |
| 7 | CWE-89 | Direction injection | 5.3 | Direction symbol not whitelisted |
| 8 | CWE-20 | LIMIT type confusion | 5.3 | `.limit("10; DROP TABLE")` — no type checking |
| 9 | CWE-116 | Incomplete escaping | 6.5 | Only escapes single quotes, ignores backslashes/NULL bytes |

### Comparison: SomeORM (Ruby) vs Generic ORM (Temper)

Both ORMs were generated with AI assistance using comparable prompts (3-4 prompts, same basic goals: build a composable, immutable SQL query builder). The results demonstrate how language choice fundamentally determines security outcomes.

| Metric | SomeORM (Ruby) | Generic ORM (Temper) |
|--------|----------------|---------------------|
| **SQL injection vulnerabilities** | **9 critical/high** | **0** |
| **CVSS score** | **9.8 (Critical)** | **N/A (no vulns)** |
| **Identifier validation** | None — direct interpolation | SafeIdentifier sealed type (`[a-zA-Z_][a-zA-Z0-9_]*`) |
| **Value escaping** | Single-quote only via `gsub` | Typed SqlPart hierarchy (6 types, sealed interface) |
| **Mass assignment protection** | None | Changeset `cast()` whitelist via `List<SafeIdentifier>` |
| **Field name safety** | Accepts arbitrary strings | Requires `SafeIdentifier` (compile-time enforced) |
| **WHERE clause safety** | Accepts raw SQL strings | Accepts only `SqlFragment` (pre-built via SqlBuilder) |
| **Parameterized queries** | None — pure concatenation | Escaping-based (correct for SQLite) |
| **Languages supported** | 1 (Ruby) | **6** (JS, Python, Rust, Java, Lua, C#) |
| **Security fix propagation** | Manual, per-codebase | Automatic — 1 commit fixes all 6 backends |

### Why the Difference?

The Ruby ORM's insecurity is not a Ruby problem — it's a **design problem that Ruby doesn't prevent**. Ruby allows arbitrary string interpolation into SQL without friction. The path of least resistance for both humans and AI is `"SELECT * FROM #{table}"`.

Temper's type system makes this impossible:
- `from()` requires `SafeIdentifier`, not `String`
- `where()` requires `SqlFragment`, not `String`
- `cast()` requires `List<SafeIdentifier>`, not `List<String>`
- `SqlPart` is a sealed interface — there's no way to inject raw, unescaped content

When an AI generates code in Temper, the type system constrains it to produce secure output. When an AI generates code in Ruby, the language offers no such constraints.

### The Cross-Compilation Advantage

The Generic ORM compiles from one Temper source to 6 idiomatic backend languages. When the MITRE analysis found 3 ORM-level concerns (column name type downgrade, SqlDate escaping, SqlFloat64 NaN), **one commit fixed all 6 backends simultaneously**. In a traditional multi-language setup, each fix would require independent implementation, review, and release per language.

## License

MIT License - feel free to use this for learning or building upon.

---

**Built with ❤️ and inspired by Ecto's elegant design.**
