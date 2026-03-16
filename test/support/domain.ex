# SPDX-FileCopyrightText: 2025 ash_api_spec contributors <https://github.com/ash-project/ash_api_spec/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshApiSpec.Test.Domain do
  @moduledoc """
  Test domain for AshApiSpec integration testing.
  """
  use Ash.Domain,
    otp_app: :ash_api_spec

  resources do
    resource AshApiSpec.Test.Todo
    resource AshApiSpec.Test.TodoComment
    resource AshApiSpec.Test.User
    resource AshApiSpec.Test.UserSettings
    resource AshApiSpec.Test.OrgTodo
    resource AshApiSpec.Test.Task
    resource AshApiSpec.Test.NotExposed
    resource AshApiSpec.Test.Post
    resource AshApiSpec.Test.PostComment
    resource AshApiSpec.Test.NoRelationshipsResource
    resource AshApiSpec.Test.EmptyResource
    resource AshApiSpec.Test.MapFieldResource
    resource AshApiSpec.Test.Content
    resource AshApiSpec.Test.Article
    resource AshApiSpec.Test.Subscription
    resource AshApiSpec.Test.TenantSetting
    resource AshApiSpec.Test.InputParsing.Resource
    resource AshApiSpec.Test.NestedMapResource
  end
end
