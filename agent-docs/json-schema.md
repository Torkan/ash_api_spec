# JSON Output Schema

Complete reference for the JSON structure produced by `AshApiSpec.JsonSerializer`.

**File**: `lib/ash_api_spec/json_serializer.ex`

## API

```elixir
# Convert to JSON string
AshApiSpec.JsonSerializer.to_json(spec, pretty: true) :: {:ok, String.t()} | {:error, term()}

# Convert to plain map (intermediate, useful for inspection)
AshApiSpec.JsonSerializer.to_map(spec) :: map()
```

## Root Structure

```json
{
  "version": "1.0.0",
  "resources": [ Resource, ... ],
  "types": [ Type, ... ],
  "entrypoints": [ Entrypoint, ... ]
}
```

## Resource

```json
{
  "name": "Todo",
  "module": "MyApp.Todo",
  "embedded": false,
  "primary_key": ["id"],
  "fields": {
    "title": { Field },
    "status": { Field }
  },
  "relationships": {
    "user": { Relationship },
    "comments": { Relationship }
  },
  "description": "A todo item",           // optional, omitted if nil
  "multitenancy": {                        // optional, omitted if nil
    "strategy": "attribute",
    "global": false,
    "attribute": "org_id"
  }
}
```

**Notes**:
- `module` is a qualified string (Elixir prefix stripped): `"MyApp.Todo"` not `"Elixir.MyApp.Todo"`
- `fields` and `relationships` are objects keyed by name (not arrays)
- `identities` is not currently serialized (internal use only)

## Field

```json
{
  "kind": "attribute",
  "type": { Type },
  "allow_nil": true,
  "writable": true,
  "has_default": false,
  "filterable": true,
  "sortable": true,
  "primary_key": false,
  "sensitive": false,
  "select_by_default": true,
  "description": "The title",             // optional
  "arguments": [ Argument, ... ],          // optional, only for calculations
  "aggregate_kind": "count"                // optional, only for aggregates
}
```

**`kind` values**: `"attribute"`, `"calculation"`, `"aggregate"`

## Type

Polymorphic based on `kind`. All types share these base fields:

```json
{
  "kind": "string",
  "name": "String",
  "allow_nil": true,
  "module": "Ash.Type.String"             // optional
}
```

### By kind

**Primitives** (`string`, `integer`, `boolean`, `float`, `decimal`, `uuid`, `date`, `datetime`, `utc_datetime`, `utc_datetime_usec`, `naive_datetime`, `time`, `time_usec`, `duration`, `binary`, `atom`, `ci_string`, `term`):
```json
{ "kind": "string", "name": "String", "allow_nil": true }
```

**Enum**:
```json
{
  "kind": "enum",
  "name": "Status",
  "module": "MyApp.Status",
  "values": ["pending", "active", "closed"],
  "allow_nil": false
}
```

**Type reference** (inline pointer to a named type in `types` array):
```json
{
  "kind": "type_ref",
  "name": "Status",
  "module": "MyApp.Status",
  "allow_nil": true
}
```

**Array**:
```json
{
  "kind": "array",
  "name": "Array",
  "item_type": { Type },
  "allow_nil": true
}
```

**Union**:
```json
{
  "kind": "union",
  "name": "Union",
  "members": [
    {
      "name": "text",
      "type": { Type },
      "tag": "type",                       // optional
      "tag_value": "text"                  // optional
    }
  ],
  "allow_nil": true
}
```

**Map** (with or without field constraints):
```json
{
  "kind": "map",
  "name": "Map",
  "fields": [                              // optional, omitted if unconstrained
    { "name": "key", "type": { Type }, "allow_nil": true }
  ],
  "allow_nil": true
}
```

**Struct**:
```json
{
  "kind": "struct",
  "name": "TaskStats",
  "instance_of": "MyApp.TaskStats",
  "fields": [
    { "name": "count", "type": { Type }, "allow_nil": true }
  ],
  "allow_nil": true
}
```

**Keyword**:
```json
{
  "kind": "keyword",
  "name": "Keyword",
  "fields": [
    { "name": "verbose", "type": { Type }, "allow_nil": true }
  ],
  "allow_nil": true
}
```

**Tuple**:
```json
{
  "kind": "tuple",
  "name": "Tuple",
  "element_types": [
    { "name": "lat", "type": { Type }, "allow_nil": true }
  ],
  "allow_nil": true
}
```

**Resource reference**:
```json
{
  "kind": "resource",
  "name": "User",
  "resource_module": "MyApp.User",
  "allow_nil": true
}
```

**Embedded resource reference**:
```json
{
  "kind": "embedded_resource",
  "name": "TodoMetadata",
  "resource_module": "MyApp.TodoMetadata",
  "allow_nil": true
}
```

**Unknown** (unrecognized Ash type):
```json
{
  "kind": "unknown",
  "name": "Unknown",
  "module": "SomeCustom.Type",
  "allow_nil": true
}
```

## Relationship

```json
{
  "type": "has_many",
  "cardinality": "many",
  "destination": "MyApp.Comment",
  "allow_nil": true,
  "filterable": true,
  "sortable": false,
  "description": "Comments on this post"   // optional
}
```

**`type` values**: `"has_many"`, `"has_one"`, `"belongs_to"`, `"many_to_many"`
**`cardinality` values**: `"one"`, `"many"`

## Entrypoint

```json
{
  "resource": "MyApp.Todo",
  "action": { Action }
}
```

**Note**: The `config` field from `%Entrypoint{}` is intentionally **not serialized** — it contains internal extension structs.

## Action

```json
{
  "type": "create",
  "primary": true,
  "get": false,
  "arguments": [ Argument, ... ],
  "metadata": [ Metadata, ... ],
  "description": "Create a new todo",      // optional
  "accept": ["title", "body"],             // optional
  "require_attributes": ["title"],         // optional
  "allow_nil_input": ["body"],             // optional
  "returns": { Type },                     // optional, generic actions only
  "pagination": { Pagination }             // optional, read list actions only
}
```

**`type` values**: `"read"`, `"create"`, `"update"`, `"destroy"`, `"action"`

## Argument

```json
{
  "name": "filter",
  "type": { Type },
  "allow_nil": true,
  "has_default": false,
  "sensitive": false,
  "description": "Filter expression"       // optional
}
```

## Metadata

```json
{
  "name": "token",
  "type": { Type },
  "allow_nil": false,
  "description": "Auth token"              // optional
}
```

## Pagination

```json
{
  "offset": true,
  "keyset": false,
  "required": false,
  "countable": true,
  "default_limit": 25,
  "max_page_size": 100
}
```

## Serialization Conventions

1. **Module atoms → strings**: `Elixir.MyApp.User` becomes `"MyApp.User"` (Elixir prefix stripped)
2. **Atom values → strings**: `:has_many` becomes `"has_many"`, `:pending` becomes `"pending"`
3. **Optional fields omitted**: nil values are not included in JSON (not set to `null`)
4. **Named maps**: `%{title: %Field{}}` becomes `{"title": { Field }}` (atom keys → string keys)
5. **Pretty printing**: Mix task always pretty-prints; `to_json/2` accepts `pretty: true/false`
6. **JSON library**: Uses Jason for encoding
