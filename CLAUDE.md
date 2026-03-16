# AshApiSpec - AI Assistant Guide

## Project Overview

**AshApiSpec** generates a language-agnostic API specification from [Ash](https://ash-hq.org) resources and actions. It produces structured IR (Elixir structs) that can be serialized to JSON, enabling downstream code generators (TypeScript, OpenAPI, etc.) to build typed clients.

- **Version**: 0.1.0
- **Elixir**: ~> 1.15
- **Key deps**: `ash ~> 3.18`, `spark ~> 2.0`, `jason ~> 1.0`
- **License**: MIT
- **Repo**: <https://github.com/ash-project/ash_api_spec>

## Commands

```bash
mix test                                # Run all tests (async-safe, ETS data layer)
mix test test/ash_api_spec/             # Run spec tests only
mix ash_api_spec.dump                   # Dump API spec JSON to stdout
mix ash_api_spec.dump -o spec.json      # Dump to file
mix credo --strict                      # Lint
mix dialyzer                            # Type checking
```

## Architecture

### Pipeline Overview

```
OTP App
  -> Domain Discovery (Ash.Info.domains)
  -> Action Filtering (optional: action_entrypoints)
  -> Reachability Analysis (depth-first type graph traversal)
  -> Resource Building (fields, relationships, identities)
  -> Action Building (arguments, metadata, returns, pagination)
  -> Type Resolution (Ash types -> language-agnostic Type structs)
  -> Output: %AshApiSpec{resources, types, entrypoints}
  -> JSON Serialization (optional)
```

### Module Map

| Module | Role |
|--------|------|
| `AshApiSpec` | Top-level struct + `generate/1` entry point, lookup helpers |
| `AshApiSpec.Generator` | Orchestrates the full pipeline |
| `AshApiSpec.Generator.Reachability` | Depth-first type graph traversal with cycle detection |
| `AshApiSpec.Generator.ResourceBuilder` | Builds `%Resource{}` from Ash resource modules |
| `AshApiSpec.Generator.ActionBuilder` | Builds `%Action{}` from Ash action structs |
| `AshApiSpec.Generator.TypeResolver` | Resolves Ash types to `%Type{}` IR structs |
| `AshApiSpec.JsonSerializer` | Converts IR structs to JSON-compatible maps/strings |
| `Mix.Tasks.AshApiSpec.Dump` | Mix task for CLI spec generation |

### IR Structs

All defined in `lib/ash_api_spec/`:

| Struct | File | Purpose |
|--------|------|---------|
| `AshApiSpec` | `ash_api_spec.ex` | Root container: `resources`, `types`, `entrypoints` |
| `Resource` | `resource.ex` | Resource shape: fields (map), relationships (map), identities, multitenancy |
| `Action` | `action.ex` | Operation: arguments, accept, metadata, returns, pagination |
| `Field` | `field.ex` | Attribute/calculation/aggregate with resolved type |
| `Argument` | `argument.ex` | Action or calculation parameter |
| `Relationship` | `relationship.ex` | Resource connection with type, cardinality, destination |
| `Type` | `type.ex` | Recursive type descriptor (25+ kinds) |
| `Entrypoint` | `entrypoint.ex` | Resource-action pair with extension config |
| `Metadata` | `metadata.ex` | Action metadata field |
| `Pagination` | `pagination.ex` | Offset/keyset pagination config |

See [agent-docs/ir-structs.md](agent-docs/ir-structs.md) for full struct field documentation.

### Key Design Decisions

1. **Resources vs Entrypoints separation**: Resources are pure type/shape definitions. Actions live in entrypoints paired with their resource module. This avoids duplication when multiple actions reference the same resource.

2. **Type references (`type_ref`)**: Named types (enums, NewTypes) use `kind: :type_ref` inline and their full definitions live in `spec.types`. Same pattern as resources — prevents circular references and reduces spec size.

3. **Dual-level reachability recursion**: Root resources (explicitly listed) traverse action arguments. Discovered resources (via relationships) only traverse fields/relationships — prevents exponential reachability explosion.

4. **Deterministic output**: All lists sorted by module name for reproducible output across runs.

5. **Fields stored as maps**: `fields: %{atom => Field}` and `relationships: %{atom => Relationship}` for O(1) lookup. The `Resource` module provides accessor helpers.

## Generator Options

```elixir
AshApiSpec.generate(
  otp_app: :my_app,                           # Required: OTP app to scan

  # Optional: filter which actions become entrypoints
  action_entrypoints: [
    {MyResource, :create},                    # Simple tuple form
    %{resource: MyResource, action: :read,    # Map form with extension config
      config: %{ext_key: %{...}}}
  ],

  # Optional: force-include regardless of reachability
  overrides: [
    always: [
      resources: [AlwaysIncludeResource],
      types: [AlwaysIncludeType]
    ]
  ],

  # Optional: include private fields (all default false)
  include_private_attributes?: false,
  include_private_calculations?: false,
  include_private_aggregates?: false,
  include_private_relationships?: false,
  include_private_arguments?: false
)
```

## Type Resolution

The `TypeResolver` maps Ash types to language-agnostic `%Type{}` structs:

| Ash Type | Type Kind | Notes |
|----------|-----------|-------|
| `:string`, `Ash.Type.String` | `:string` | Primitives map 1:1 |
| `:integer`, `:float`, `:decimal` | `:integer`, `:float`, `:decimal` | |
| `:boolean`, `:uuid`, `:atom` | `:boolean`, `:uuid`, `:atom` | |
| `{:array, inner}` | `:array` | `item_type` set recursively |
| Ash.Type.Enum subtype | `:enum` | `values` populated |
| Ash.Type.NewType subtype | `:type_ref` | Reference; full def in `spec.types` |
| Ash.Type.Union | `:union` | `members` list with tag info |
| Ash.Type.Map | `:map` | `fields` if constrained |
| Ash.Type.Keyword | `:keyword` | `fields` if constrained |
| Ash.Type.Struct | `:struct` | `instance_of` + `fields` |
| Embedded resource | `:embedded_resource` | `resource_module` set |
| Non-embedded resource | `:resource` | `resource_module` set |
| `:atom` with `one_of:` | `:enum` | Inline enum from constraints |
| Unrecognized | `:unknown` | Module + constraints preserved |

See [agent-docs/type-system.md](agent-docs/type-system.md) for complete type resolution details.

## JSON Output Schema

The serializer (`AshApiSpec.JsonSerializer`) produces:

```json
{
  "version": "1.0.0",
  "resources": [{ "name", "module", "embedded", "primary_key", "fields", "relationships", ... }],
  "types": [{ "kind", "name", "values?", "members?", "fields?", "item_type?", ... }],
  "entrypoints": [{ "resource", "action": { "type", "arguments", "metadata", ... } }]
}
```

Key behaviors:
- Module atoms converted to qualified strings (`MyApp.User`)
- Optional fields omitted when nil (not set to null)
- `Entrypoint.config` is **not serialized** (internal extension structs)
- Pretty-printing enabled by default in mix task

See [agent-docs/json-schema.md](agent-docs/json-schema.md) for full JSON structure.

## Test Infrastructure

### Setup

- **Test app**: `AshApiSpec.TestApp` (OTP app with supervisor)
- **Domain**: `AshApiSpec.Test.Domain` registers all test resources
- **Data layer**: ETS (in-memory, no persistence needed)
- **Config**: `config/config.exs` sets `ash_domains: [AshApiSpec.Test.Domain]`
- **Compile paths**: Test env includes `test/support/`

### Test Resources

Located in `test/support/resources/`:

| Resource | Purpose |
|----------|---------|
| `Todo` | Kitchen-sink resource: all field kinds, complex types, unions, aggregates, calculations, pagination variants, generic actions |
| `User` | Identities, actor-scoped actions, relationships |
| `TodoComment` | Child resource, embedded attributes, union types |
| `Task` | Field name mapping, action metadata, struct arguments |
| `Post`, `PostComment` | Relationship testing |
| `OrgTodo` | Multitenancy configuration |
| `Content`, `Article` | Content type hierarchy |
| `Subscription`, `TenantSetting` | Specialized scenarios |
| `EmptyResource` | Minimal (UUID only) |
| `NoRelationshipsResource` | No relationships |
| `MapFieldResource`, `NestedMapResource` | Map type testing |
| `InputParsing.*` (18 modules) | Complex input type edge cases |

Embedded resources in `test/support/resources/embedded/`:
- `TodoMetadata` — comprehensive embedded with nested maps, unions, calculations
- `TodoContent/*` — union member embedded resources
- `ZodOrder/Node*` — ordering test resources

Custom types in `test/support/types/`:
- `ContentItem`, `CustomIdentifier`, `CustomMetadata`

### Test Patterns

```elixir
# Tests are async-safe
use ExUnit.Case, async: true

# Common pattern: generate spec, extract, assert
{:ok, spec} = AshApiSpec.generate(otp_app: :ash_api_spec)
resource = AshApiSpec.get_resource!(spec, AshApiSpec.Test.Todo)
assert resource.name == "Todo"

# Lower-level testing
action = Ash.Resource.Info.action(AshApiSpec.Test.Todo, :read)
result = ActionBuilder.build(AshApiSpec.Test.Todo, action)
assert result.type == :read
```

## File Locations Quick Reference

| Purpose | Path |
|---------|------|
| Main module + AppSpec struct | `lib/ash_api_spec.ex` |
| Generator pipeline | `lib/ash_api_spec/generator.ex` |
| Reachability analysis | `lib/ash_api_spec/generator/reachability.ex` |
| Resource builder | `lib/ash_api_spec/generator/resource_builder.ex` |
| Action builder | `lib/ash_api_spec/generator/action_builder.ex` |
| Type resolver | `lib/ash_api_spec/generator/type_resolver.ex` |
| JSON serializer | `lib/ash_api_spec/json_serializer.ex` |
| IR structs | `lib/ash_api_spec/{resource,action,field,argument,relationship,type,entrypoint,metadata,pagination}.ex` |
| Mix task | `lib/mix/tasks/ash_api_spec.dump.ex` |
| Test domain | `test/support/domain.ex` |
| Test resources | `test/support/resources/` |
| Test types | `test/support/types/` |

## Deep-Dive Documentation

- [agent-docs/ir-structs.md](agent-docs/ir-structs.md) — Full IR struct field reference and relationships
- [agent-docs/type-system.md](agent-docs/type-system.md) — Type resolution pipeline and all type kinds
- [agent-docs/generator-pipeline.md](agent-docs/generator-pipeline.md) — Generator orchestration, reachability algorithm, and data flow
- [agent-docs/json-schema.md](agent-docs/json-schema.md) — Complete JSON output schema reference
