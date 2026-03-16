# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.MapFieldResource do
  @moduledoc false
  use Ash.Resource,
    domain: AshApiSpec.Test.Domain,
    data_layer: Ash.DataLayer.Ets


  attributes do
    uuid_primary_key :id

    attribute :metadata, AshApiSpec.Test.CustomMetadata do
      public? true
    end
  end

  actions do
    default_accept :*
    defaults [:read, :destroy, create: :*, update: :*]
  end
end
