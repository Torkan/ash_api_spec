# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.PostComment do
  @moduledoc """
  Test resource for post comments.
  """
  use Ash.Resource,
    domain: AshApiSpec.Test.Domain,
    data_layer: Ash.DataLayer.Ets


  ets do
    private? true
  end

  attributes do
    uuid_primary_key :id
    attribute :content, :string, allow_nil?: false, public?: true
    attribute :approved, :boolean, default: false, public?: true
  end

  relationships do
    belongs_to :post, AshApiSpec.Test.Post, public?: true
    belongs_to :author, AshApiSpec.Test.User, public?: true
  end

  actions do
    defaults [:create, :read, :update, :destroy]
  end
end
