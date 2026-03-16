# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.GeneratorTest do
  use ExUnit.Case, async: true

  describe "generate/1" do
    test "generates spec for otp_app" do
      assert {:ok, %AshApiSpec{} = spec} = AshApiSpec.generate(otp_app: :ash_api_spec)
      assert spec.version == "1.0.0"
      assert is_list(spec.resources)
      assert spec.resources != []
    end

    test "all resources have names and modules" do
      {:ok, spec} = AshApiSpec.generate(otp_app: :ash_api_spec)

      for resource <- spec.resources do
        assert is_binary(resource.name)
        assert is_atom(resource.module)
        assert is_boolean(resource.embedded?)
        assert is_map(resource.fields)
        assert is_map(resource.relationships)
      end

      assert is_list(spec.entrypoints)
      assert spec.entrypoints != []
    end

    test "includes Todo resource" do
      {:ok, spec} = AshApiSpec.generate(otp_app: :ash_api_spec)

      todo = Enum.find(spec.resources, &(&1.module == AshApiSpec.Test.Todo))
      assert todo != nil
      assert todo.name == "Todo"

      # Should have fields
      assert Map.has_key?(todo.fields, :id)
      assert Map.has_key?(todo.fields, :title)
    end

    test "includes User resource" do
      {:ok, spec} = AshApiSpec.generate(otp_app: :ash_api_spec)

      user = Enum.find(spec.resources, &(&1.module == AshApiSpec.Test.User))
      assert user != nil
    end

    test "with action filter narrows entrypoints to specified actions" do
      {:ok, spec} =
        AshApiSpec.generate(
          otp_app: :ash_api_spec,
          action_entrypoints: [{AshApiSpec.Test.Todo, :read}]
        )

      assert Enum.any?(spec.entrypoints, fn e ->
               e.resource == AshApiSpec.Test.Todo and e.action.name == :read
             end)

      # Only one entrypoint for Todo :read
      assert length(spec.entrypoints) == 1
    end

    test "with action filter, reachable resources have no entrypoints" do
      {:ok, spec} =
        AshApiSpec.generate(
          otp_app: :ash_api_spec,
          action_entrypoints: [{AshApiSpec.Test.Todo, :read}]
        )

      # User is reachable via Todo's belongs_to but was not explicitly listed
      user = Enum.find(spec.resources, &(&1.module == AshApiSpec.Test.User))
      assert user != nil
      refute Enum.any?(spec.entrypoints, &(&1.resource == AshApiSpec.Test.User))
    end

    test "resources have properly resolved field types" do
      {:ok, spec} = AshApiSpec.generate(otp_app: :ash_api_spec)

      todo = Enum.find(spec.resources, &(&1.module == AshApiSpec.Test.Todo))
      assert todo.fields[:title].type.kind == :string
    end

    test "named type fields use type_ref, spec.types has full definitions" do
      {:ok, spec} =
        AshApiSpec.generate(
          otp_app: :ash_api_spec,
          action_entrypoints: [{AshApiSpec.Test.Todo, :read}]
        )

      todo = Enum.find(spec.resources, &(&1.module == AshApiSpec.Test.Todo))

      # Status field should be a type_ref inline
      status_type = todo.fields[:status].type
      assert status_type.kind == :type_ref
      assert status_type.module == AshApiSpec.Test.Todo.Status

      # spec.types should have the full definition
      status_def = Enum.find(spec.types, &(&1.module == AshApiSpec.Test.Todo.Status))
      assert status_def != nil
      assert status_def.kind == :enum
      assert :pending in status_def.values
    end

    test "resources are sorted by module name" do
      {:ok, spec} = AshApiSpec.generate(otp_app: :ash_api_spec)

      module_names = Enum.map(spec.resources, &Module.split(&1.module))
      assert module_names == Enum.sort(module_names)
    end
  end

  describe "overrides" do
    # Use NoRelationshipsResource as a narrow entrypoint — it has no relationships
    # and only primitive fields (id, name), so its reachable set is minimal.
    @narrow_entrypoints [{AshApiSpec.Test.NoRelationshipsResource, :read}]

    test "always_resources forces inclusion of unreachable resources" do
      {:ok, spec_without} =
        AshApiSpec.generate(
          otp_app: :ash_api_spec,
          action_entrypoints: @narrow_entrypoints
        )

      refute Enum.any?(spec_without.resources, &(&1.module == AshApiSpec.Test.User))

      {:ok, spec_with} =
        AshApiSpec.generate(
          otp_app: :ash_api_spec,
          action_entrypoints: @narrow_entrypoints,
          overrides: [always: [resources: [AshApiSpec.Test.User]]]
        )

      user = Enum.find(spec_with.resources, &(&1.module == AshApiSpec.Test.User))
      assert user != nil
      # Always-resources have no entrypoints
      refute Enum.any?(spec_with.entrypoints, &(&1.resource == AshApiSpec.Test.User))
    end

    test "always_resources also discovers their field types via reachability" do
      {:ok, spec} =
        AshApiSpec.generate(
          otp_app: :ash_api_spec,
          action_entrypoints: @narrow_entrypoints,
          overrides: [always: [resources: [AshApiSpec.Test.NotExposed]]]
        )

      # NotExposed has a belongs_to :todo relationship, so Todo should also be reachable
      assert Enum.any?(spec.resources, &(&1.module == AshApiSpec.Test.Todo))
    end

    test "always_types forces inclusion of standalone types" do
      {:ok, spec_without} =
        AshApiSpec.generate(
          otp_app: :ash_api_spec,
          action_entrypoints: @narrow_entrypoints
        )

      type_modules_without = Enum.map(spec_without.types, & &1.module)

      {:ok, spec_with} =
        AshApiSpec.generate(
          otp_app: :ash_api_spec,
          action_entrypoints: @narrow_entrypoints,
          overrides: [always: [types: [AshApiSpec.Test.Todo.Status]]]
        )

      type_modules_with = Enum.map(spec_with.types, & &1.module)

      refute AshApiSpec.Test.Todo.Status in type_modules_without
      assert AshApiSpec.Test.Todo.Status in type_modules_with
    end

    test "empty overrides has no effect" do
      {:ok, spec_without} =
        AshApiSpec.generate(
          otp_app: :ash_api_spec,
          action_entrypoints: [{AshApiSpec.Test.Todo, :read}]
        )

      {:ok, spec_with} =
        AshApiSpec.generate(
          otp_app: :ash_api_spec,
          action_entrypoints: [{AshApiSpec.Test.Todo, :read}],
          overrides: []
        )

      assert length(spec_without.resources) == length(spec_with.resources)
      assert length(spec_without.types) == length(spec_with.types)
    end
  end
end
