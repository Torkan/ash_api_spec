# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.NoRelationshipsResource do
  @moduledoc """
  Test resource without any relationships.
  """
  use Ash.Resource,
    domain: AshApiSpec.Test.Domain,
    data_layer: Ash.DataLayer.Ets


  ets do
    private? true
  end

  attributes do
    uuid_primary_key :id
    attribute :name, :string, public?: true
  end

  actions do
    defaults [:read]
  end
end
