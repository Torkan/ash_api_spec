# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.Todo.OwnerCalculation do
  @moduledoc """
  Calculation for todo owner information.
  """
  use Ash.Resource.Calculation

  @impl true
  def load(_query, _opts, _context) do
    [:user]
  end

  @impl true
  def calculate(records, _opts, _context) do
    # Return the owner (user) for each todo
    Enum.map(records, fn record ->
      record.user
    end)
  end
end
