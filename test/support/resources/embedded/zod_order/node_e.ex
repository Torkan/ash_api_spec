# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.ZodOrder.NodeE do
  @moduledoc "Leaf node for Zod declaration order testing."
  use Ash.Resource, data_layer: :embedded, domain: nil


  attributes do
    uuid_primary_key :id
    attribute :value, :string, public?: true, allow_nil?: false
  end
end
