data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

locals {
  source = jsondecode(file("${path.module}/policy.json"))

  modules = setunion(
    local.source.required_modules,
    var.modules == null ? local.source.default_modules : var.modules,
  )
  granted_actions = concat(
    ["iam:GetRole"],
    flatten([for id in local.modules : local.source.modules[id]]),
  )

  # policy.json uses the CloudFormation names of these two values.
  statements = jsondecode(replace(
    replace(
      jsonencode(local.source.statements[var.access_mode]),
      "$${AWS::Partition}", data.aws_partition.current.partition,
    ),
    "$${AWS::AccountId}", data.aws_caller_identity.current.account_id,
  ))
  granted_statements = [
    for statement in local.statements : merge(statement, {
      Action = [for action in statement.Action : action if contains(local.granted_actions, action)]
    })
    if length(setintersection(statement.Action, local.granted_actions)) > 0
  ]

  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = local.granted_statements
  })

  snoozedb_account_id = split(":", var.snoozedb_principal_arn)[4]
}

resource "aws_iam_role" "snoozedb" {
  # SnoozeDB only reads the access mode of a role with this exact name.
  name        = local.source.role_name
  description = "Cross-account access for SnoozeDB"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      # The account, not the ARN: AWS binds an ARN used here to an internal ID, so recreating the
      # SnoozeDB identity would break this role. The condition restricts it to the exact identity.
      Principal = { AWS = "arn:aws:iam::${local.snoozedb_account_id}:root" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = { "sts:ExternalId" = var.external_id }
        ArnEquals    = { "aws:PrincipalArn" = var.snoozedb_principal_arn }
      }
    }]
  })

  tags = merge(var.tags, { "snoozedb:access-mode" = var.access_mode })
}

resource "aws_iam_role_policy" "snoozedb" {
  name   = "SnoozeDBAccess"
  role   = aws_iam_role.snoozedb.id
  policy = local.policy
}
