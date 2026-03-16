# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.EmptyResource do
  @moduledoc """
  Test resource with minimal configuration.
  """
  use Ash.Resource,
    domain: AshApiSpec.Test.Domain,
    data_layer: Ash.DataLayer.Ets


  ets do
    private? true
  end

  attributes do
    uuid_primary_key :id, public?: false
  end

  actions do
    defaults [:read]
  end
end
