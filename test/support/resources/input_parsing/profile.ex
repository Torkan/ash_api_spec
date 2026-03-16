# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.InputParsing.Profile do
  @moduledoc """
  Embedded resource for testing input parsing with nested resources.

  Contains fields with various naming conventions to test:
  - Standard snake_case fields
  - Fields requiring DSL mapping
  """
  use Ash.Resource,
    data_layer: :embedded


  attributes do
    attribute :display_name, :string do
      allow_nil? false
      public? true
    end

    attribute :bio_text_1, :string do
      allow_nil? true
      public? true
    end

    attribute :is_public?, :boolean do
      default true
      public? true
    end

    attribute :follower_count, :integer do
      default 0
      public? true
    end
  end

  actions do
    defaults [:read, :destroy, create: :*, update: :*]
  end
end
