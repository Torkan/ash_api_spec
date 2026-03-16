# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.TodoTimestamp do
  @moduledoc """
  Test TypedStruct for todo timestamp data.
  """
  use Ash.TypedStruct

  typed_struct do
    field(:created_by, :string, allow_nil?: false, description: "Test")
    field(:created_at, :utc_datetime, allow_nil?: false, description: "Test")
    field(:updated_by, :string, description: "Test")
    field(:updated_at, :utc_datetime, description: "Test")
  end
end
