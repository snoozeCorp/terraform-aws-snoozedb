variable "access_mode" {
  type        = string
  description = "What SnoozeDB may change: `read_only` (nothing), `tag_scoped` (only resources tagged `snoozedb:managed=true`) or `account_wide` (every resource of the selected modules). Both write modes refuse to stop or scale resources tagged as production."

  validation {
    condition     = contains(["read_only", "tag_scoped", "account_wide"], var.access_mode)
    error_message = "access_mode must be read_only, tag_scoped or account_wide."
  }
}

variable "external_id" {
  type        = string
  description = "External ID of the connection. It is the default of `ExternalId` in the CloudFormation template that you can download from SnoozeDB when you add the AWS account."

  validation {
    condition     = can(regex("^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$", var.external_id))
    error_message = "external_id must be the UUID shown by SnoozeDB, in lowercase."
  }
}

variable "snoozedb_principal_arn" {
  type        = string
  description = "ARN of the SnoozeDB identity that may assume the role. It is the default of `SnoozeDBPrincipalArn` in the CloudFormation template that you can download from SnoozeDB."

  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:(user|role)/[A-Za-z0-9_+=,.@/-]+$", var.snoozedb_principal_arn))
    error_message = "snoozedb_principal_arn must be the ARN of one IAM user or role, without wildcards."
  }
}

variable "modules" {
  type        = set(string)
  description = "Permission modules to enable. `null` enables the same default set as SnoozeDB; the README lists every module. `rds-management` and `resource-tagging` are always included."
  default     = null

  validation {
    condition = var.modules == null ? true : alltrue([
      for id in var.modules : contains(keys(jsondecode(file("${path.module}/policy.json")).modules), id)
    ])
    error_message = "modules contains an unknown permission module. The README lists the valid ones."
  }
}

variable "tags" {
  type        = map(string)
  description = "Extra tags for the role. `snoozedb:access-mode` is always set by the module, because SnoozeDB reads the mode from it."
  default     = {}
}
