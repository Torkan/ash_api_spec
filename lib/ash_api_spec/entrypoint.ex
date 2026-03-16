# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Entrypoint do
  @moduledoc """
  Represents an action entrypoint in the API specification.

  Each entrypoint pairs a resource module with an action definition,
  representing an operation that clients can invoke.

  The `config` map carries extension-specific metadata, namespaced by
  extension key (e.g., `config.ash_api_spec`). The generator passes
  this through opaquely — only the extension that populated it reads it.
  """

  @type t :: %__MODULE__{
          resource: atom(),
          action: AshApiSpec.Action.t(),
          config: map()
        }

  defstruct [:resource, :action, config: %{}]
end
