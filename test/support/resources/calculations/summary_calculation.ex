# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.SummaryCalculation do
  @moduledoc """
  Summary calculation for todos.
  """
  use Ash.Resource.Calculation

  @impl true
  def load(_query, _opts, _context) do
    []
  end

  @impl true
  def calculate(records, _opts, _context) do
    Enum.map(records, fn _record ->
      # Return a sample TodoStatistics struct for testing
      %AshApiSpec.Test.TodoStatistics{
        view_count: 42,
        edit_count: 7,
        completion_time_seconds: 1800,
        difficulty_rating: 3.5,
        all_completed?: false,
        performance_metrics: %{
          focus_time_seconds: 900,
          interruption_count: 3,
          efficiency_score: 0.85,
          task_complexity: "medium"
        }
      }
    end)
  end
end
