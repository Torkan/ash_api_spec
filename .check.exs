# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

[
  tools: [
    {:compiler, "mix compile --warnings-as-errors"},
    {:format, "mix format --check-formatted"},
    {:credo, "mix credo --strict"},
    {:sobelow, "mix sobelow --config"}
  ]
]
