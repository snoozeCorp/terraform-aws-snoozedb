terraform {
  required_version = ">= 1.7"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = "eu-west-1"
}

variable "snoozedb_external_id" {
  type        = string
  description = "ExternalId default in the CloudFormation template from SnoozeDB."
}

variable "snoozedb_principal_arn" {
  type        = string
  description = "SnoozeDBPrincipalArn default in the same template."
}

module "snoozedb" {
  source = "../.."

  access_mode            = "tag_scoped"
  external_id            = var.snoozedb_external_id
  snoozedb_principal_arn = var.snoozedb_principal_arn
}

output "snoozedb_role_arn" {
  description = "ARN of the role. SnoozeDB does not ask for it."
  value       = module.snoozedb.role_arn
}
