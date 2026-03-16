# IR Struct Reference

Complete field-level documentation for all intermediate representation structs.

## AshApiSpec (Root)

**File**: `lib/ash_api_spec.ex`

```elixir
%AshApiSpec{
  version: "1.0.0",           # String.t() — spec format version
  resources: [],               # [Resource.t()] — all reachable resources
  types: [],                   # [Type.t()] — named type definitions (enums, NewTypes, TypedStructs)
  entrypoints: []              # [Entrypoint.t()] — resource-action pairs clients can invoke
}
```

**Lookup helpers** (all defined on `AshApiSpec`):
- `resource_lookup(spec)` → `%{module => Resource.t()}`
- `action_lookup(spec)` → `%{{module, action_name} => Action.t()}`
- `get_resource(spec, module)` → `{:ok, Resource.t()} | :error`
- `get_resource!(spec, module)` → `Resource.t()` (raises)
- `has_resource?(spec, module)` → `boolean()`
- `get_field(spec, module, field_name)` → `{:ok, Field.t()} | :error`
- `get_relationship(spec, module, rel_name)` → `{:ok, Relationship.t()} | :error`
- `get_field_or_relationship(spec, module, name)` → `{:ok, Field.t() | Relationship.t()} | :error`
- `get_action(spec, module, action_name)` → `{:ok, Action.t()} | :error`
- `get_identity(spec, module, identity_name)` → `{:ok, map()} | :error`
- `primary_key(spec, module)` → `{:ok, [atom()]} | :error`

## Resource

**File**: `lib/ash_api_spec/resource.ex`

```elixir
%AshApiSpec.Resource{
  name: "Todo",                # String.t() — last segment of module name
  module: MyApp.Todo,          # atom() — the Ash resource module
  embedded?: false,            # boolean()
  primary_key: [:id],          # [atom()] — primary key field names
  description: nil,            # String.t() | nil
  fields: %{                   # %{atom() => Field.t()} — attributes + calculations + aggregates
    title: %Field{...},
    completed: %Field{...}
  },
  relationships: %{            # %{atom() => Relationship.t()}
    user: %Relationship{...}
  },
  identities: %{               # %{atom() => %{keys: [atom()]}}
    unique_title: %{keys: [:title]}
  },
  multitenancy: %{             # map() | nil
    strategy: :attribute,
    global?: false,
    attribute: :org_id
  }
}
```

**Helpers** (on `AshApiSpec.Resource`):
- `get_field(resource, name)` → `Field.t() | nil`
- `get_relationship(resource, name)` → `Relationship.t() | nil`
- `get_identity(resource, name)` → `map() | nil`
- `has_field?(resource, name)` → `boolean()` (checks both fields and relationships)
- `all_fields(resource)` → `[Field.t()]`
- `fields_by_kind(resource, :attribute | :calculation | :aggregate)` → `[Field.t()]`
- `all_relationships(resource)` → `[Relationship.t()]`
- `field_names(resource)` → `[atom()]`
- `relationship_names(resource)` → `[atom()]`
- `accessible_relationships(resource, allowed_resources)` → `[Relationship.t()]`
- `accepted_fields(resource, action)` → `[Field.t()]`

## Action

**File**: `lib/ash_api_spec/action.ex`

```elixir
%AshApiSpec.Action{
  name: :create,               # atom()
  type: :create,               # :read | :create | :update | :destroy | :action
  description: nil,            # String.t() | nil
  primary?: true,              # boolean()
  get?: false,                 # boolean() — single-record read
  arguments: [],               # [Argument.t()]
  accept: [:title, :body],     # [atom()] | nil — accepted field names (CRUD actions)
  require_attributes: [:title], # [atom()] | nil
  allow_nil_input: [:body],    # [atom()] | nil
  metadata: [],                # [Metadata.t()]
  returns: nil,                # Type.t() | nil — only for generic actions (type: :action)
  pagination: nil              # Pagination.t() | nil — only for read list actions
}
```

## Field

**File**: `lib/ash_api_spec/field.ex`

```elixir
%AshApiSpec.Field{
  name: :title,                # atom()
  kind: :attribute,            # :attribute | :calculation | :aggregate
  type: %Type{...},            # Type.t() — resolved type
  allow_nil?: false,           # boolean()
  writable?: true,             # boolean() — true for attributes, false for calcs/aggs
  has_default?: false,         # boolean()
  description: nil,            # String.t() | nil
  filterable?: true,           # boolean()
  sortable?: true,             # boolean()
  primary_key?: false,         # boolean()
  sensitive?: false,           # boolean()
  select_by_default?: true,    # boolean()
  arguments: nil,              # [Argument.t()] | nil — calculations only
  aggregate_kind: nil          # atom() | nil — :count, :sum, etc. (aggregates only)
}
```

## Argument

**File**: `lib/ash_api_spec/argument.ex`

```elixir
%AshApiSpec.Argument{
  name: :filter,               # atom()
  type: %Type{...},            # Type.t() — resolved type
  allow_nil?: true,            # boolean()
  has_default?: false,         # boolean()
  description: nil,            # String.t() | nil
  sensitive?: false            # boolean()
}
```

## Relationship

**File**: `lib/ash_api_spec/relationship.ex`

```elixir
%AshApiSpec.Relationship{
  name: :comments,             # atom()
  type: :has_many,             # :has_many | :has_one | :belongs_to | :many_to_many
  cardinality: :many,          # :one | :many
  destination: MyApp.Comment,  # atom() — destination resource module
  allow_nil?: true,            # boolean()
  description: nil,            # String.t() | nil
  filterable?: true,           # boolean()
  sortable?: false             # boolean()
}
```

## Type

**File**: `lib/ash_api_spec/type.ex`

The most complex struct — recursive and polymorphic. Different `kind` values use different fields.

```elixir
%AshApiSpec.Type{
  kind: :string,               # kind() — see full list below
  name: "String",              # String.t()
  module: Ash.Type.String,     # atom() | nil — Ash type module
  constraints: [],             # keyword() | nil — original Ash constraints
  allow_nil?: nil,             # boolean() | nil

  # --- Kind-specific fields (most are nil unless relevant) ---
  values: nil,                 # [atom()] — for :enum
  members: nil,                # [%{name: atom(), type: Type.t()}] — for :union
  resource_module: nil,        # atom() — for :resource / :embedded_resource
  fields: nil,                 # [%{name: atom(), type: Type.t(), allow_nil?: boolean()}] — for :map / :struct / :keyword
  instance_of: nil,            # atom() — for :struct (the wrapping module)
  item_type: nil,              # Type.t() — for :array
  element_types: nil           # [%{name: atom(), type: Type.t(), allow_nil?: boolean()}] — for :tuple
}
```

**All type kinds:**
`:string`, `:integer`, `:boolean`, `:float`, `:decimal`, `:uuid`, `:date`, `:datetime`,
`:utc_datetime`, `:utc_datetime_usec`, `:naive_datetime`, `:time`, `:time_usec`,
`:duration`, `:binary`, `:atom`, `:ci_string`, `:term`, `:enum`, `:union`,
`:resource`, `:embedded_resource`, `:map`, `:struct`, `:array`, `:tuple`,
`:keyword`, `:type_ref`, `:any`, `:unknown`

**Helpers** (on `AshApiSpec.Type`):
- `effective_module(type)` → `atom()` — returns `instance_of || module`
- `effective_resource(type)` → `atom()` — returns `resource_module || effective_module`
- `resource_kind?(type)` → `boolean()` — true for `:resource` or `:embedded_resource`
- `has_fields?(type)` → `boolean()` — true if non-empty `fields` or `element_types`
- `get_fields(type)` → `[field_descriptor]` — returns `fields || element_types`
- `find_field(type, name)` → `field_descriptor | nil`
- `find_field_type(type, name)` → `Type.t() | nil`
- `find_member(type, name)` → `member | nil` — for unions

## Entrypoint

**File**: `lib/ash_api_spec/entrypoint.ex`

```elixir
%AshApiSpec.Entrypoint{
  resource: MyApp.Todo,        # atom() — resource module
  action: %Action{...},       # Action.t()
  config: %{}                  # map() — extension-specific metadata, namespaced by ext key
}
```

The `config` map is opaque to the generator — extensions can store arbitrary data keyed by their namespace. It is **not included** in JSON serialization.

## Metadata

**File**: `lib/ash_api_spec/metadata.ex`

```elixir
%AshApiSpec.Metadata{
  name: :token,               # atom()
  type: %Type{...},           # Type.t()
  allow_nil?: false,           # boolean()
  description: nil             # String.t() | nil
}
```

## Pagination

**File**: `lib/ash_api_spec/pagination.ex`

```elixir
%AshApiSpec.Pagination{
  offset?: true,               # boolean()
  keyset?: false,              # boolean()
  required?: false,            # boolean()
  countable?: true,            # boolean()
  default_limit: 25,           # non_neg_integer() | nil
  max_page_size: 100           # non_neg_integer() | nil
}
```

## Struct Relationship Diagram

```
AshApiSpec
├── resources: [Resource]
│   ├── fields: %{atom => Field}
│   │   ├── type: Type
│   │   └── arguments: [Argument] (calculations only)
│   │       └── type: Type
│   ├── relationships: %{atom => Relationship}
│   │   └── destination: atom → references Resource.module
│   └── identities: %{atom => %{keys: [atom]}}
├── types: [Type] (named type definitions)
│   └── Type is recursive (members, fields, item_type contain Type)
└── entrypoints: [Entrypoint]
    ├── resource: atom → references Resource.module
    └── action: Action
        ├── arguments: [Argument] → type: Type
        ├── metadata: [Metadata] → type: Type
        ├── returns: Type | nil
        └── pagination: Pagination | nil
```
