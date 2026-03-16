# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.ContentItem do
  @moduledoc """
  Union type for polymorphic content items.
  """

  use Ash.Type.NewType,
    subtype_of: :union,
    constraints: [
      types: [
        article: [
          type: :struct,
          constraints: [instance_of: AshApiSpec.Test.Article]
        ]
      ]
    ]
end
