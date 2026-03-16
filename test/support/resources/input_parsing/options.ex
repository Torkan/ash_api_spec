# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.InputParsing.Options do
  @moduledoc """
  NewType for testing input parsing with action arguments.

  Tests typescript_field_names callback with argument types.
  """
  use Ash.Type.NewType,
    subtype_of: :map,
    constraints: [
      fields: [
        cache_enabled_1?: [type: :boolean, allow_nil?: true],
        retry_limit: [type: :integer, allow_nil?: true]
      ]
    ]

  # String values are the exact TypeScript names (no additional formatting)
  def typescript_field_names do
    [
      cache_enabled_1?: "cacheEnabled1"
    ]
  end
end
