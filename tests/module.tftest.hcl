mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
}

variables {
  access_mode            = "tag_scoped"
  external_id            = "00000000-0000-4000-8000-000000000000"
  snoozedb_principal_arn = "arn:aws:iam::111122223333:user/snoozedb"
}

run "same_policies_as_the_app" {
  command = plan

  module {
    source = "./tests/all-policies"
  }

  assert {
    condition     = output.count > 3 && length(output.different) == 0
    error_message = "Policies that differ from the app: ${join(", ", output.different)}"
  }

  assert {
    condition     = length(output.different_default) == 0
    error_message = "The default modules differ from the app in: ${join(", ", output.different_default)}"
  }
}

run "role" {
  command = plan

  variables {
    tags = { team = "platform", "snoozedb:access-mode" = "account_wide" }
  }

  assert {
    condition     = aws_iam_role.snoozedb.name == "SnoozeDBAccessRole"
    error_message = "SnoozeDB only reads the access mode of SnoozeDBAccessRole."
  }

  assert {
    condition     = aws_iam_role.snoozedb.tags == tomap({ team = "platform", "snoozedb:access-mode" = "tag_scoped" })
    error_message = "The mode tag must match access_mode, whatever var.tags contains."
  }

  assert {
    condition = jsondecode(aws_iam_role.snoozedb.assume_role_policy).Statement == [{
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::111122223333:root" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = { "sts:ExternalId" = "00000000-0000-4000-8000-000000000000" }
        ArnEquals    = { "aws:PrincipalArn" = "arn:aws:iam::111122223333:user/snoozedb" }
      }
    }]
    error_message = "The role must trust only the exact SnoozeDB identity with the External ID."
  }

  assert {
    condition     = aws_iam_role_policy.snoozedb.policy == output.policy_json
    error_message = "The attached policy must be the one that the output shows."
  }
}

run "rejects_an_unknown_mode" {
  command = plan
  variables {
    access_mode = "admin"
  }
  expect_failures = [var.access_mode]
}

run "rejects_an_empty_external_id" {
  command = plan
  variables {
    external_id = ""
  }
  expect_failures = [var.external_id]
}

run "rejects_a_whole_account_as_principal" {
  command = plan
  variables {
    snoozedb_principal_arn = "arn:aws:iam::111122223333:root"
  }
  expect_failures = [var.snoozedb_principal_arn]
}

run "rejects_a_wildcard_principal" {
  command = plan
  variables {
    snoozedb_principal_arn = "arn:aws:iam::111122223333:user/*"
  }
  expect_failures = [var.snoozedb_principal_arn]
}

run "rejects_an_unknown_module" {
  command = plan
  variables {
    modules = ["ec2-managment"]
  }
  expect_failures = [var.modules]
}
