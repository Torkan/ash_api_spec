# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.Todo.Percentage do
  @moduledoc """
  A NewType wrapping :float with a custom typescript_type_name.
  Demonstrates that NewTypes with typescript_type_name are respected.
  """
  use Ash.Type.NewType, subtype_of: :float

  def typescript_type_name, do: "CustomTypes.Percentage"
end
