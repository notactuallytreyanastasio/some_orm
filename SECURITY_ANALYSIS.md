# MITRE CWE Security Analysis - SomeORM

**Analysis Date**: 2026-03-08
**Severity Rating**: 🔴 **CRITICAL** - Multiple SQL Injection Vectors
**Overall Grade**: F (Unsafe for production use)

---

## Executive Summary

This ORM implementation contains **9 CRITICAL SQL injection vulnerabilities** across nearly every method. The codebase provides minimal input validation and relies almost entirely on developer discipline rather than secure-by-default design. **This code should NOT be used in any production environment without complete rewrite of input handling.**

---

## Critical Vulnerabilities (CWE-89: SQL Injection)

### 🔴 CRITICAL #1: Table Name Injection

**Location**: `query.rb:6-7`, `query.rb:83`
**CWE**: CWE-89 (SQL Injection)
**CVSS Score**: 9.8 (Critical)

```ruby
def initialize(table_name)
  @table = table_name  # No validation
end

# to_sql line 83:
sql_parts << "FROM #{table}"  # Direct interpolation
```

**Exploit**:
```ruby
# Attacker controls table_name
SomeORM.from("users; DROP TABLE users; --").to_sql
# => "SELECT * FROM users; DROP TABLE users; --"

# Or data exfiltration
SomeORM.from("users UNION SELECT password FROM admin_users").to_sql
# => "SELECT * FROM users UNION SELECT password FROM admin_users"
```

**Impact**: Complete database compromise, data exfiltration, data destruction

**Fix Required**: Whitelist table names or use identifier quoting

---

### 🔴 CRITICAL #2: SELECT Field Injection

**Location**: `query.rb:16-19`, `query.rb:79`
**CWE**: CWE-89 (SQL Injection)
**CVSS Score**: 9.1 (Critical)

```ruby
def select(*fields)
  new_query = clone_query
  new_query.instance_variable_set(:@select_fields, fields.flatten)
  new_query
end

# to_sql line 79:
sql_parts << "SELECT #{select_fields.join(', ')}"
```

**Exploit**:
```ruby
# Inject subquery
SomeORM.from('users')
  .select('id', '(SELECT password FROM admin_users LIMIT 1) as stolen')
  .to_sql
# => "SELECT id, (SELECT password FROM admin_users LIMIT 1) as stolen FROM users"

# Inject functions for timing attacks
SomeORM.from('users')
  .select('id', "CASE WHEN (SELECT COUNT(*) FROM admin_users WHERE password LIKE 'a%') > 0 THEN SLEEP(5) ELSE 1 END")
  .to_sql
```

**Impact**: Data exfiltration, blind SQL injection, timing attacks

**Fix Required**: Quote identifiers, validate field names against schema

---

### 🔴 CRITICAL #3: WHERE Clause Injection (Raw SQL)

**Location**: `query.rb:23-27`, `query.rb:87`
**CWE**: CWE-89 (SQL Injection)
**CVSS Score**: 9.8 (Critical)

```ruby
def where(conditions)
  new_query = clone_query
  new_query.instance_variable_get(:@where_conditions) << conditions
  new_query
end

# to_sql line 87:
sql_parts << "WHERE #{where_conditions.join(' AND ')}"
```

**Exploit**:
```ruby
# Bypass authentication
user_input = "1=1 OR '1'='1"
SomeORM.from('users')
  .where("id = #{user_input}")
  .to_sql
# => "SELECT * FROM users WHERE id = 1=1 OR '1'='1"

# Comment out rest of query
user_input = "1; DROP TABLE users; --"
SomeORM.from('users')
  .where("id = #{user_input}")
  .to_sql
# => "SELECT * FROM users WHERE id = 1; DROP TABLE users; --"
```

**Impact**: Authentication bypass, data exfiltration, data destruction

**Fix Required**: Never accept raw SQL, use parameterized queries only

---

### 🔴 CRITICAL #4: Comparison Operator Field Injection

**Location**: `query.rb:30-48`
**CWE**: CWE-89 (SQL Injection)
**CVSS Score**: 8.6 (High)

```ruby
def eq(field, value)
  "#{field} = #{quote_value(value)}"  # field is not quoted!
end
```

**Exploit**:
```ruby
q = SomeORM.from('users')

# Inject SQL through field name
q.where(q.eq("id) OR 1=1; --", 1)).to_sql
# => "SELECT * FROM users WHERE id) OR 1=1; -- = 1"

# Inject functions
q.where(q.gt("(SELECT COUNT(*) FROM admin_users)", 0)).to_sql
# => "SELECT * FROM users WHERE (SELECT COUNT(*) FROM admin_users) > 0"

# Exploit all comparison operators
q.where(q.lt("id) UNION SELECT password FROM admin_users WHERE (1", 1)).to_sql
```

**Impact**: Data exfiltration, logic bypass, information disclosure

**Fix Required**: Quote field identifiers, validate against schema

---

### 🔴 CRITICAL #5: GROUP BY Injection

**Location**: `query.rb:51-54`, `query.rb:92`
**CWE**: CWE-89 (SQL Injection)
**CVSS Score**: 8.1 (High)

```ruby
def group_by(*fields)
  new_query = clone_query
  new_query.instance_variable_set(:@group_fields, fields.flatten)
  new_query
end

# to_sql line 92:
sql_parts << "GROUP BY #{group_fields.join(', ')}"
```

**Exploit**:
```ruby
SomeORM.from('orders')
  .group_by('user_id; DROP TABLE orders; --')
  .to_sql
# => "SELECT * FROM orders GROUP BY user_id; DROP TABLE orders; --"

# Or inject HAVING clause
SomeORM.from('orders')
  .group_by('user_id HAVING COUNT(*) > 0 UNION SELECT password FROM admin_users')
  .to_sql
```

**Impact**: Data destruction, data exfiltration

**Fix Required**: Quote identifiers, validate field names

---

### 🔴 CRITICAL #6: ORDER BY Field Injection

**Location**: `query.rb:58-62`, `query.rb:97-100`
**CWE**: CWE-89 (SQL Injection)
**CVSS Score**: 8.1 (High)

```ruby
def order_by(field, direction: :asc)
  new_query = clone_query
  new_query.instance_variable_get(:@order_clauses) << { field: field, direction: direction }
  new_query
end

# to_sql lines 97-100:
order_parts = order_clauses.map do |clause|
  "#{clause[:field]} #{clause[:direction].to_s.upcase}"
end
```

**Exploit**:
```ruby
# Inject through field name
SomeORM.from('users')
  .order_by('id; DROP TABLE users; --', direction: :asc)
  .to_sql
# => "SELECT * FROM users ORDER BY id; DROP TABLE users; -- ASC"

# Case-based timing attack
SomeORM.from('users')
  .order_by('CASE WHEN (SELECT password FROM admin_users LIMIT 1) LIKE "a%" THEN 1 ELSE 2 END')
  .to_sql
```

**Impact**: Data destruction, blind SQL injection via timing

**Fix Required**: Quote field identifiers, validate against schema

---

### 🟡 MEDIUM #7: ORDER BY Direction Injection

**Location**: `query.rb:98`
**CWE**: CWE-89 (SQL Injection)
**CVSS Score**: 5.3 (Medium)

```ruby
"#{clause[:field]} #{clause[:direction].to_s.upcase}"
```

**Exploit**:
```ruby
# Direction accepts any symbol/string
SomeORM.from('users')
  .order_by('id', direction: 'ASC; DROP TABLE users; --')
  .to_sql
# => "SELECT * FROM users ORDER BY id ASC; DROP TABLE USERS; --"

# Or sneakier
SomeORM.from('users')
  .order_by('id', direction: :'asc LIMIT 1000000')
  .to_sql
# => "SELECT * FROM users ORDER BY id ASC LIMIT 1000000"
# (Overrides later LIMIT clause)
```

**Impact**: Data destruction, denial of service

**Fix Required**: Whitelist direction to only [:asc, :desc]

---

### 🟡 MEDIUM #8: LIMIT Type Confusion

**Location**: `query.rb:65-68`, `query.rb:105`
**CWE**: CWE-20 (Improper Input Validation)
**CVSS Score**: 5.3 (Medium)

```ruby
def limit(count)
  new_query = clone_query
  new_query.instance_variable_set(:@limit_value, count)  # No type check
  new_query
end

# to_sql line 105:
sql_parts << "LIMIT #{limit_value}"
```

**Exploit**:
```ruby
# Pass string instead of integer
SomeORM.from('users')
  .limit('10; DROP TABLE users; --')
  .to_sql
# => "SELECT * FROM users LIMIT 10; DROP TABLE users; --"

# Or inject subquery
SomeORM.from('users')
  .limit('(SELECT COUNT(*) FROM admin_users)')
  .to_sql
# => "SELECT * FROM users LIMIT (SELECT COUNT(*) FROM admin_users)"
```

**Impact**: Data destruction, information disclosure

**Fix Required**: Validate limit is a positive integer, convert with .to_i

---

### 🟡 MEDIUM #9: Incomplete String Escaping

**Location**: `query.rb:123-136`
**CWE**: CWE-116 (Improper Encoding or Escaping of Output)
**CVSS Score**: 6.5 (Medium)

```ruby
def quote_value(value)
  case value
  when String
    "'#{value.gsub("'", "''")}'"  # Only escapes single quotes
  # ...
  end
end
```

**Vulnerabilities**:

1. **No backslash escaping**: Depending on database `sql_mode`, backslashes may need escaping
2. **No NULL byte handling**: `\0` can truncate strings in some contexts
3. **No encoding validation**: Multi-byte character exploits
4. **No LIKE escaping**: `%` and `_` wildcards not escaped

**Exploit**:
```ruby
# Potential issues (database-dependent):
q = SomeORM.from('users')

# LIKE wildcard injection (if used in LIKE context)
q.where(q.eq('name', '%admin%'))  # Becomes a wildcard match

# Backslash issues (MySQL with NO_BACKSLASH_ESCAPES disabled)
q.where(q.eq('name', "test\\'"))  # May escape the closing quote

# NULL byte truncation (C-based database drivers)
q.where(q.eq('name', "admin\x00-- rest ignored"))
```

**Impact**: Context-dependent SQL injection, logic bypass

**Fix Required**: Use database-specific escaping functions, handle encoding

---

## Additional Security Issues

### 🟡 CWE-200: Information Exposure

**Issue**: All internal fields are exposed via `attr_reader`

```ruby
attr_reader :table, :select_fields, :where_conditions, :order_clauses,
            :group_fields, :limit_value
```

**Impact**: Attackers can inspect query internals, making exploitation easier

**Fix**: Make readers private or remove them

---

### 🟡 CWE-707: Improper Neutralization

**Issue**: No defense-in-depth. One mistake anywhere in the call chain = full compromise

**Impact**: System relies entirely on developers never making mistakes

**Fix**: Implement multiple layers of validation, sanitization, and escaping

---

### 🟢 CWE-502: Deserialization (Not Present - Good!)

**Note**: No deserialization of untrusted data detected. This is good.

---

## Secure Coding Violations

### 1. No Input Validation

- Table names not validated against schema
- Field names not validated against schema
- No type checking on any parameter
- No length limits

### 2. No Output Encoding

- Identifiers not quoted (should use backticks, double-quotes, or brackets depending on DB)
- Only minimal string escaping in `quote_value`

### 3. Unsafe Defaults

- Accepts raw SQL by default (`.where()`)
- No warnings or deprecation notices on dangerous methods

### 4. No Parameterization

- Everything uses string concatenation
- No support for bound parameters / prepared statements

### 5. Principle of Least Privilege Violation

- Exposes all internals via `attr_reader`
- No access controls on dangerous methods

---

## Attack Scenarios

### Scenario 1: User Search Feature

```ruby
# Controller code
search_term = params[:search]
results = SomeORM.from('users')
  .where("name LIKE '%#{search_term}%'")
  .to_sql

# Attacker input: %'; DROP TABLE users; --
# Generated SQL:
# SELECT * FROM users WHERE name LIKE '%%'; DROP TABLE users; --%'
```

**Result**: Database destroyed

---

### Scenario 2: Dynamic Sorting

```ruby
# Controller code
sort_field = params[:sort_by]  # User-controlled
direction = params[:direction]  # User-controlled

query = SomeORM.from('products')
  .order_by(sort_field, direction: direction.to_sym)
  .to_sql

# Attacker input:
#   sort_by: "price; DELETE FROM products WHERE 1=1; --"
#   direction: "asc"
# Generated SQL:
# SELECT * FROM products ORDER BY price; DELETE FROM products WHERE 1=1; -- ASC
```

**Result**: All products deleted

---

### Scenario 3: Schema-based Attack

```ruby
# Attacker can control class definition or table name
class Evil < SomeORM::Schema
  table_name "users WHERE 1=1; DROP TABLE sessions; --"
end

Evil.from.to_sql
# => "SELECT * FROM users WHERE 1=1; DROP TABLE sessions; --"
```

**Result**: Session table destroyed

---

## Recommendations

### Immediate Actions (Required for ANY use)

1. **Add identifier quoting** for all table and column names
   ```ruby
   def quote_identifier(name)
     # PostgreSQL/MySQL
     "\"#{name.gsub('"', '""')}\""
     # Or MySQL: "`#{name.gsub('`', '``')}`"
   end
   ```

2. **Whitelist table names** against a known schema
   ```ruby
   ALLOWED_TABLES = %w[users products orders].freeze

   def initialize(table_name)
     unless ALLOWED_TABLES.include?(table_name)
       raise ArgumentError, "Invalid table: #{table_name}"
     end
     @table = table_name
   end
   ```

3. **Remove raw SQL from `.where()`** entirely
   - Force use of comparison operators only
   - Or clearly mark as `.where_raw()` with big warning

4. **Validate direction parameter**
   ```ruby
   def order_by(field, direction: :asc)
     unless [:asc, :desc].include?(direction.to_sym)
       raise ArgumentError, "Invalid direction"
     end
     # ...
   end
   ```

5. **Type-check limit**
   ```ruby
   def limit(count)
     count = count.to_i
     raise ArgumentError, "Limit must be positive" unless count > 0
     # ...
   end
   ```

### Long-term Fixes

1. **Implement prepared statements / parameterization**
   - Build queries with placeholders
   - Bind values separately
   - Never concatenate values into SQL

2. **Schema-aware validation**
   - Introspect database schema
   - Validate all identifiers against schema
   - Reject unknown tables/columns

3. **Use database-specific escaping**
   - PostgreSQL: `PG::Connection.escape_string`
   - MySQL: `Mysql2::Client.escape`
   - SQLite: Use parameterized queries

4. **Add query analysis**
   - Detect dangerous patterns (`;`, `--`, `/*`)
   - Warn or block multi-statement queries
   - Rate limit query complexity

5. **Security testing**
   - Add SQLMap-style injection tests
   - Fuzz all parameters
   - Test with malicious Unicode

---

## Testing Recommendations

### Security Test Suite Needed

```ruby
# test/security_test.rb
def test_table_name_injection
  malicious = "users; DROP TABLE users; --"
  assert_raises(SecurityError) do
    SomeORM.from(malicious)
  end
end

def test_field_injection_in_select
  query = SomeORM.from('users')
  malicious = "(SELECT password FROM admin)"
  # Should either raise error or quote the identifier
  result = query.select(malicious).to_sql
  refute_includes result, "SELECT password"
end

def test_where_sql_injection
  query = SomeORM.from('users')
  malicious = "1=1; DROP TABLE users; --"
  # Should not allow raw SQL
  assert_raises(SecurityError) do
    query.where("id = #{malicious}")
  end
end
```

---

## Comparison to Secure ORMs

| Feature | SomeORM | ActiveRecord | Sequel | Ecto |
|---------|---------|--------------|--------|------|
| **Identifier Quoting** | ❌ None | ✅ Yes | ✅ Yes | ✅ Yes |
| **Parameterization** | ❌ None | ✅ Yes | ✅ Yes | ✅ Yes |
| **Schema Validation** | ❌ None | ⚠️ Optional | ✅ Yes | ✅ Yes |
| **Raw SQL Safety** | ❌ Unsafe by default | ⚠️ `.where("raw")` unsafe | ⚠️ `.where("raw")` unsafe | ✅ Fragments checked |
| **Type Checking** | ❌ None | ⚠️ Partial | ✅ Yes | ✅ Yes |
| **SQL Injection Protection** | ❌ **NONE** | ✅ **Good** | ✅ **Excellent** | ✅ **Excellent** |

---

## CVSS Summary

**Overall CVSS v3.1 Score**: **9.8 - CRITICAL**

- Attack Vector: Network (if exposed via web app)
- Attack Complexity: Low
- Privileges Required: None
- User Interaction: None
- Scope: Changed
- Confidentiality Impact: High
- Integrity Impact: High
- Availability Impact: High

---

## Conclusion

**This ORM is UNSAFE for any production use and should be considered a teaching example only.**

Every method that accepts user input is vulnerable to SQL injection. The lack of identifier quoting, parameter validation, and reliance on developer discipline makes this code fundamentally insecure.

**Recommended Actions**:
1. ⛔ **Do NOT use in production**
2. ⚠️ Add security tests BEFORE any other development
3. 🔧 Implement all "Immediate Actions" from recommendations
4. 📚 Study Sequel or Ecto's source code for secure patterns
5. 🧪 Fuzz-test all methods with SQLMap payloads

**Bottom Line**: This is a good learning project for understanding query builders, but requires a complete security overhaul before any real-world use.
