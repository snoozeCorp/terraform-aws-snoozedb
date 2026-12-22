# Compares the module with the policies that the SnoozeDB app computes for the same options.
terraform {
  required_version = ">= 1.7"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

locals {
  cases = jsondecode(file("${path.module}/cases.json"))
}

module "case" {
  source   = "../.."
  for_each = local.cases

  access_mode            = each.value.access_mode
  modules                = each.value.modules
  external_id            = "00000000-0000-4000-8000-000000000000"
  snoozedb_principal_arn = "arn:aws:iam::111122223333:user/snoozedb"
}

module "default" {
  source   = "../.."
  for_each = toset(["read_only", "tag_scoped", "account_wide"])

  access_mode            = each.value
  external_id            = "00000000-0000-4000-8000-000000000000"
  snoozedb_principal_arn = "arn:aws:iam::111122223333:user/snoozedb"
}

output "count" {
  description = "Number of compared policies."
  value       = length(local.cases)
}

output "different" {
  description = "Cases where the module and the app disagree."
  value = [
    for name, expected in local.cases : name
    if expected.sha256 != sha256(jsonencode([
      for statement in jsondecode(module.case[name].policy_json).Statement :
      merge(statement, { Action = sort(statement.Action) })
    ]))
  ]
}

output "different_default" {
  description = "Modes where leaving modules out does not select the app's default set."
  value = [
    for mode, result in module.default : mode
    if result.policy_json != module.case["${mode}/default"].policy_json
  ]
}
