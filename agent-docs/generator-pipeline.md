# Generator Pipeline

Detailed documentation of the generation pipeline, reachability algorithm, and data flow.

## Entry Point

**File**: `lib/ash_api_spec/generator.ex`

```elixir
AshApiSpec.generate(opts) :: {:ok, AshApiSpec.t()} | {:error, term()}
```

The `AshApiSpec` module delegates to `AshApiSpec.Generator.generate/1`.

## Pipeline Stages

### 1. Domain Discovery

```elixir
domains = Ash.Info.domains(otp_app)
```

Discovers all Ash domains registered for the OTP app. Each domain contains a list of resources.

### 2. Action Filter Normalization

If `action_entrypoints` is provided, normalizes to `{resource, action_name, config}` triples:

```elixir
# Input forms:
{MyResource, :create}                                      # tuple
%{resource: MyResource, action: :create, config: %{...}}   # map with config

# Normalized to:
{MyResource, :create, %{}}
{MyResource, :create, %{ext_key: %{...}}}
```

Also builds a `resource → action_names` map for reachability:
```elixir
%{MyResource => [:create, :read], OtherResource => [:list]}
```

### 3. Reachability Entry Construction

Builds entries for the reachability pass:

- **With action filter**: `{resource, [action_names]}` — only traverse specified action arguments
- **Without filter**: `resource_module` atoms — traverse all public action arguments
- **Always-include resources**: Appended with `[]` action names (fields/relationships only, no action args)

### 4. Reachability Analysis

```elixir
{reachable_resources, standalone_types} = Reachability.find_reachable(entries, visibility_opts)
```

Returns:
- `reachable_resources` — resource modules reachable from root entries
- `standalone_types` — named type modules (enums, NewTypes) discovered during traversal

Results are in depth-first order (dependencies before dependents).

### 5. Resource Building

```elixir
resources = reachable_resources
|> Enum.sort_by(&Module.split/1)
|> Enum.map(&ResourceBuilder.build(&1, visibility_opts))
```

Each resource module becomes a `%Resource{}` with fields, relationships, and identities.

### 6. Type Definition Building

```elixir
types = standalone_types
|> Enum.sort_by(&Module.split/1)
|> Enum.map(&TypeResolver.resolve_definition/1)
```

Each named type module becomes a full `%Type{}` definition.

### 7. Entrypoint Building

**Without filter**: One entrypoint per public action on each reachable resource.
**With filter**: One entrypoint per `{resource, action, config}` triple from the normalized entries.

Entrypoints are sorted by `{Module.split(resource), action_name}` for determinism.

### 8. Assembly

```elixir
%AshApiSpec{
  version: "1.0.0",
  resources: resources,
  types: types,
  entrypoints: entrypoints
}
```

## Reachability Algorithm

**File**: `lib/ash_api_spec/generator/reachability.ex`

### Purpose

Discover all resources and named types reachable from a set of root resources by traversing the type graph.

### Algorithm

```
function find_reachable(entries, visibility_opts):
  visited = {}
  resources = []
  types = []

  for each entry in entries:
    {resource, action_names} = normalize(entry)
    if resource not in visited:
      visited = visited ∪ {resource}
      traverse_resource(resource, action_names, visited)

  return {unique(resources), unique(types)}
```

### Resource Traversal

For each resource, three passes:

**Pass 1 — Fields** (attributes, calculations, aggregates):
```
for each field in resource (respecting visibility):
  traverse_type(field.type, field.constraints)
```

**Pass 2 — Relationships**:
```
for each relationship in resource (respecting visibility):
  dest = relationship.destination
  if dest not in visited:
    visited = visited ∪ {dest}
    traverse_resource(dest, [], visited)  # [] = no action args
    resources = resources ++ [dest]
```

**Pass 3 — Action Arguments** (only for root resources with specified actions):
```
for each action in resource (filtered by action_names):
  for each argument in action (respecting visibility):
    traverse_type(argument.type, argument.constraints)
```

### Type Traversal

Recursive traversal of the Ash type graph:

```
function traverse_type(type, constraints):
  if type is named_type_module:
    if type in visited: return
    visited = visited ∪ {type}
    types = types ++ [type]
    {unwrapped, merged_constraints} = unwrap_new_type(type, constraints)
    traverse_type(unwrapped, merged_constraints)

  case type:
    {:array, inner} →
      traverse_type(inner, constraints[:items] || [])

    Ash.Type.Struct →
      if instance_of is resource:
        traverse_resource_ref(instance_of)
      else:
        traverse_field_constraints(constraints)

    Ash.Type.Union →
      for each member in constraints[:types]:
        traverse_type(member.type, member.constraints)

    Ash.Type.Map, Ash.Type.Keyword, Ash.Type.Tuple →
      traverse_field_constraints(constraints)

    resource_module (is_resource?) →
      traverse_resource_ref(resource_module)

    _ → done
```

### Key Properties

1. **Depth-first order**: Dependencies before dependents — important for code generators that need declaration-before-use (e.g., Zod schemas).

2. **Dual-level recursion**: Root resources traverse action args; discovered resources do not. This prevents the reachability set from exploding through transitive action arguments.

3. **Cycle safety**: Visited set prevents infinite recursion on circular type references.

4. **Visibility-aware**: Respects `include_private_*` flags at every traversal point.

## Resource Builder

**File**: `lib/ash_api_spec/generator/resource_builder.ex`

```elixir
ResourceBuilder.build(resource_module, visibility_opts \\ []) :: Resource.t()
```

### Field Building

Fields are built from three sources merged into one map:

1. **Attributes** → `%Field{kind: :attribute, writable?: attr.writable?}`
2. **Calculations** → `%Field{kind: :calculation, writable?: false, arguments: [...]}`
3. **Aggregates** → `%Field{kind: :aggregate, writable?: false, aggregate_kind: agg.kind}`

Each field's type is resolved via `TypeResolver.resolve/2`.

### Aggregate Type Resolution

Aggregates have special type resolution:
1. Follow `aggregate.relationship_path` to find the related resource
2. Find the related field (attribute or calculation)
3. Call `Ash.Query.Aggregate.kind_to_type/3` to compute the result type
4. Fall back to `aggregate.type` if computation fails

### Relationship Building

Each Ash relationship becomes:
```elixir
%Relationship{
  type: :has_many | :has_one | :belongs_to | :many_to_many,
  cardinality: :one | :many,
  destination: destination_module
}
```

### Identity Building

Ash identities become:
```elixir
%{identity_name => %{keys: [field_names]}}
```

### Multitenancy

If configured on the resource:
```elixir
%{strategy: :attribute | :context, global?: boolean, attribute: atom}
```

## Action Builder

**File**: `lib/ash_api_spec/generator/action_builder.ex`

```elixir
ActionBuilder.build(resource_module, action, visibility_opts \\ []) :: Action.t()
```

### Argument Visibility

- Default: only public arguments (`action.arguments |> Enum.filter(& &1.public?)`)
- With `include_private_arguments?: true`: all arguments included

### Returns

Only generic actions (`type: :action`) have a return type. CRUD actions return nil — their return type is implicitly the resource itself.

### Pagination

Only built for read list actions (`type: :read, get?: false`):

```elixir
%Pagination{
  offset?: boolean,
  keyset?: boolean,
  required?: boolean,
  countable?: boolean,     # true/:by_default → true; others → false
  default_limit: integer | nil,
  max_page_size: integer | nil
}
```

## Data Flow Diagram

```
┌─────────────────────────────────────────┐
│ Input: otp_app + options                │
└──────────┬──────────────────────────────┘
           │
           ▼
    Ash.Info.domains(otp_app)
           │
           ▼
    ┌──────────────────────┐
    │ Normalize action     │
    │ entrypoints          │
    └──────────┬───────────┘
               │
               ▼
    ┌──────────────────────────────────────────────┐
    │ Reachability.find_reachable                  │
    │  • Traverse fields, relationships, args      │
    │  • Collect resources + named types           │
    │  • Cycle detection via visited set           │
    └──────┬────────────────────────┬──────────────┘
           │                        │
    [resource modules]       [type modules]
           │                        │
           ▼                        ▼
    ResourceBuilder.build    TypeResolver.resolve_definition
           │                        │
    [Resource structs]       [Type structs]
           │                        │
           └──────────┬─────────────┘
                      │
                      ▼
              ActionBuilder.build
              (for each entrypoint)
                      │
              [Entrypoint structs]
                      │
                      ▼
              %AshApiSpec{
                resources: [...],
                types: [...],
                entrypoints: [...]
              }
```

## Determinism Guarantees

All output lists are sorted by `Module.split/1` (alphabetical by qualified module name):
- `resources` sorted by resource module
- `types` sorted by type module
- `entrypoints` sorted by `{resource module, action name}`

This ensures identical output across runs given the same input, which is critical for:
- Test stability
- Diffing spec changes
- Downstream code generators producing stable output
