# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.ZodOrder.NodeB do
  @moduledoc "Depends on NodeD. Used by NodeA (diamond left branch)."
  use Ash.Resource, data_layer: :embedded, domain: nil


  attributes do
    uuid_primary_key :id
    attribute :title, :string, public?: true, allow_nil?: false
    attribute :settings, AshApiSpec.Test.ZodOrder.NodeD, public?: true, allow_nil?: true
  end
end
