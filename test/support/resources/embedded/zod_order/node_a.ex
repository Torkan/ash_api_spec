# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.ZodOrder.NodeA do
  @moduledoc "Root node. Depends on NodeB and NodeC (diamond top)."
  use Ash.Resource, data_layer: :embedded, domain: nil


  attributes do
    uuid_primary_key :id
    attribute :left, AshApiSpec.Test.ZodOrder.NodeB, public?: true, allow_nil?: true
    attribute :right, AshApiSpec.Test.ZodOrder.NodeC, public?: true, allow_nil?: true
  end
end
