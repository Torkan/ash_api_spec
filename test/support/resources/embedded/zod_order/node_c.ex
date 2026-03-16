# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.ZodOrder.NodeC do
  @moduledoc "Depends on NodeD. Used by NodeA (diamond right branch)."
  use Ash.Resource, data_layer: :embedded, domain: nil


  attributes do
    uuid_primary_key :id
    attribute :name, :string, public?: true, allow_nil?: false
    attribute :config, AshApiSpec.Test.ZodOrder.NodeD, public?: true, allow_nil?: true
  end
end
