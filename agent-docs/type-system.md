# Type System Reference

Complete documentation of how Ash types are resolved into language-agnostic `%Type{}` structs.

## Overview

The `TypeResolver` (`lib/ash_api_spec/generator/type_resolver.ex`) converts Ash type descriptors into `%AshApiSpec.Type{}` structs. It handles:

- Primitive types (string, integer, boolean, etc.)
- Container types (array, map, keyword, tuple, struct)
- Named types (enums, NewTypes) via `type_ref` indirection
- Union types with tagged discrimination
- Resource references (embedded and non-embedded)
- Recursive/nested type structures

## Public API

```elixir
# Resolve a type + constraints to a Type struct
TypeResolver.resolve(type, constraints \\ []) :: Type.t()

# Resolve a named type module to its full definition (for spec.types)
TypeResolver.resolve_definition(type_module) :: Type.t()

# Check if a module is a named type (enum or NewType)
TypeResolver.named_type_module?(term()) :: boolean()

# Unwrap NewType to underlying type with merged constraints
TypeResolver.unwrap_new_type(type, constraints) :: {type, constraints}
```

## Resolution Pipeline

```
Input: {Ash type, constraints}
  │
  ├─ nil → %Type{kind: :unknown}
  │
  ├─ {:array, inner_type} → %Type{kind: :array, item_type: resolve(inner)}
  │
  ├─ atom shorthand (:string, :integer, etc.)
  │   ├─ Check @atom_primitives map → primitive Type
  │   └─ :atom with one_of: constraint → inline enum
  │
  └─ module type
      ├─ Check @primitives map → primitive Type
      ├─ Check named_type_module? → %Type{kind: :type_ref}
      └─ Unwrap NewType, then resolve_complex:
          ├─ Ash.Type.Enum subtype → %Type{kind: :enum, values: [...]}
          ├─ Ash.Type.Union → %Type{kind: :union, members: [...]}
          ├─ Embedded resource → %Type{kind: :embedded_resource}
          ├─ Ash.Type.Struct → %Type{kind: :struct} with instance_of
          ├─ Ash.Type.Map → %Type{kind: :map} with fields
          ├─ Ash.Type.Keyword → %Type{kind: :keyword} with fields
          ├─ Ash.Type.Tuple → %Type{kind: :tuple} with element_types
          ├─ Non-embedded resource → %Type{kind: :resource}
          ├─ Atom with one_of → %Type{kind: :enum}
          └─ Fallback → %Type{kind: :unknown}
```

## Primitive Type Mapping

These are resolved directly from lookup maps — no recursion needed.

| Ash Module | Atom Shorthand | Type Kind | Name |
|------------|---------------|-----------|------|
| `Ash.Type.String` | `:string` | `:string` | `"String"` |
| `Ash.Type.Integer` | `:integer` | `:integer` | `"Integer"` |
| `Ash.Type.Boolean` | `:boolean` | `:boolean` | `"Boolean"` |
| `Ash.Type.Float` | `:float` | `:float` | `"Float"` |
| `Ash.Type.Decimal` | `:decimal` | `:decimal` | `"Decimal"` |
| `Ash.Type.UUID` | `:uuid` | `:uuid` | `"UUID"` |
| `Ash.Type.Date` | `:date` | `:date` | `"Date"` |
| `Ash.Type.DateTime` | `:datetime` | `:datetime` | `"DateTime"` |
| `Ash.Type.UtcDatetime` | `:utc_datetime` | `:utc_datetime` | `"UtcDatetime"` |
| `Ash.Type.UtcDatetimeUsec` | `:utc_datetime_usec` | `:utc_datetime_usec` | `"UtcDatetimeUsec"` |
| `Ash.Type.NaiveDatetime` | `:naive_datetime` | `:naive_datetime` | `"NaiveDatetime"` |
| `Ash.Type.Time` | `:time` | `:time` | `"Time"` |
| `Ash.Type.TimeUsec` | `:time_usec` | `:time_usec` | `"TimeUsec"` |
| `Ash.Type.DurationName` | `:duration` | `:duration` | `"Duration"` |
| `Ash.Type.Binary` | `:binary` | `:binary` | `"Binary"` |
| `Ash.Type.Atom` | `:atom` | `:atom` | `"Atom"` |
| `Ash.Type.CiString` | `:ci_string` | `:ci_string` | `"CiString"` |
| `Ash.Type.Term` | `:term` | `:term` | `"Term"` |
| `Ash.Type.Map` (no constraints) | `:map` | `:map` | `"Map"` |

## Complex Type Details

### Enum Types

**Detection**: Module implements `Ash.Type.Enum` behavior (has `values/0` function).

```elixir
# Input
attribute :status, MyApp.Status  # where Status has values [:pending, :active, :closed]

# Inline reference (in fields/arguments):
%Type{kind: :type_ref, name: "Status", module: MyApp.Status}

# Full definition (in spec.types):
%Type{kind: :enum, name: "Status", module: MyApp.Status, values: [:pending, :active, :closed]}
```

### Inline Enums

**Detection**: `:atom` type with `one_of:` constraint.

```elixir
# Input
attribute :role, :atom, constraints: [one_of: [:admin, :user, :guest]]

# Output:
%Type{kind: :enum, name: "Atom", values: [:admin, :user, :guest]}
```

### NewTypes (type_ref)

**Detection**: Module uses `Ash.Type.NewType` (has `subtype_of/0`).

```elixir
# Input
defmodule MyApp.Email do
  use Ash.Type.NewType, subtype_of: :string, constraints: [match: ~r/@/]
end

# Inline reference:
%Type{kind: :type_ref, name: "Email", module: MyApp.Email}

# Full definition (in spec.types — unwrapped):
%Type{kind: :string, name: "Email", module: MyApp.Email, constraints: [match: ~r/@/]}
```

### Arrays

```elixir
# Input
attribute :tags, {:array, :string}

# Output:
%Type{kind: :array, name: "Array", item_type: %Type{kind: :string, name: "String"}}
```

### Union Types

**Detection**: Type is `Ash.Type.Union` or has union-style constraints.

```elixir
# Input
attribute :content, :union, constraints: [
  types: [
    text: [type: :string],
    link: [type: MyApp.LinkContent, tag: :type, tag_value: "link"]
  ]
]

# Output:
%Type{
  kind: :union,
  name: "Union",
  members: [
    %{name: :text, type: %Type{kind: :string, ...}},
    %{name: :link, type: %Type{kind: :embedded_resource, ...}, tag: :type, tag_value: "link"}
  ]
}
```

### Map Types

```elixir
# Input (with field constraints)
attribute :settings, :map, constraints: [
  fields: [
    theme: [type: :string, allow_nil?: false],
    font_size: [type: :integer]
  ]
]

# Output:
%Type{
  kind: :map,
  name: "Map",
  fields: [
    %{name: :theme, type: %Type{kind: :string, ...}, allow_nil?: false},
    %{name: :font_size, type: %Type{kind: :integer, ...}, allow_nil?: true}
  ]
}
```

### Struct Types

```elixir
# Input
attribute :stats, Ash.Type.Struct, constraints: [
  instance_of: MyApp.Stats,
  fields: [count: [type: :integer], avg: [type: :float]]
]

# If MyApp.Stats is a resource:
%Type{kind: :resource, name: "Stats", resource_module: MyApp.Stats, instance_of: MyApp.Stats}

# If MyApp.Stats is not a resource:
%Type{
  kind: :struct,
  name: "Stats",
  instance_of: MyApp.Stats,
  fields: [
    %{name: :count, type: %Type{kind: :integer, ...}, allow_nil?: true},
    %{name: :avg, type: %Type{kind: :float, ...}, allow_nil?: true}
  ]
}
```

### Tuple Types

```elixir
# Input
attribute :coordinates, :tuple, constraints: [
  fields: [lat: [type: :float], lng: [type: :float]]
]

# Output:
%Type{
  kind: :tuple,
  name: "Tuple",
  element_types: [
    %{name: :lat, type: %Type{kind: :float, ...}, allow_nil?: true},
    %{name: :lng, type: %Type{kind: :float, ...}, allow_nil?: true}
  ]
}
```

### Keyword Types

```elixir
# Input
attribute :opts, :keyword, constraints: [
  fields: [verbose: [type: :boolean], limit: [type: :integer]]
]

# Output:
%Type{
  kind: :keyword,
  name: "Keyword",
  fields: [
    %{name: :verbose, type: %Type{kind: :boolean, ...}, allow_nil?: true},
    %{name: :limit, type: %Type{kind: :integer, ...}, allow_nil?: true}
  ]
}
```

### Resource References

```elixir
# Embedded resource (detected via Ash.Resource.Info.embedded?):
%Type{kind: :embedded_resource, name: "TodoMetadata", resource_module: MyApp.TodoMetadata}

# Non-embedded resource:
%Type{kind: :resource, name: "User", resource_module: MyApp.User}
```

## resolve vs resolve_definition

| Aspect | `resolve/2` | `resolve_definition/1` |
|--------|------------|----------------------|
| **Used by** | ResourceBuilder, ActionBuilder | Generator (for spec.types) |
| **Named types** | Returns `%Type{kind: :type_ref}` | Expands full definition |
| **Nested named types** | Returns `type_ref` | Still returns `type_ref` (no infinite recursion) |
| **Purpose** | Inline type references in fields/args | Full definitions in spec.types |

Example: A NewType wrapping an enum

```elixir
# resolve/2 returns:
%Type{kind: :type_ref, name: "MyNewType", module: MyApp.MyNewType}

# resolve_definition/1 returns:
%Type{kind: :enum, name: "MyNewType", module: MyApp.MyNewType, values: [:a, :b, :c]}
```

## Cycle Prevention

Named types create a natural cycle-breaking point:
- Inline references use `type_ref` (no recursion)
- Full definitions only expand one level
- Resources referenced via `resource_module` atom (not nested struct)

This means the type graph is always acyclic in the IR, even if the Ash definitions have cycles.
