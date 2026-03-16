# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.Todo.Status do
  @moduledoc """
  Todo status enumeration.
  """
  use Ash.Type.Enum, values: [:pending, :ongoing, :finished, :cancelled]
end
