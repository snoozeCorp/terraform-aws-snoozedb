# SnoozeDB role for AWS (Terraform)

Creates `SnoozeDBAccessRole`, the IAM role that [SnoozeDB](https://snoozedb.com) assumes to read your
AWS account and, if you allow it, to stop and start your non-production resources.

It gives the same permissions as the CloudFormation template that SnoozeDB offers.

## Usage

```hcl
module "snoozedb" {
  source = "github.com/snoozeCorp/terraform-aws-snoozedb?ref=v1.0.0"

  access_mode            = "tag_scoped"
  external_id            = "<ExternalId from the template>"
  snoozedb_principal_arn = "<SnoozeDBPrincipalArn from the template>"
}

output "snoozedb_role_arn" {
  value = module.snoozedb.role_arn
}
```

1. In SnoozeDB, start adding an AWS account: enter its name and ID, then continue to the IAM setup.
2. Choose "Or download the template manually". Do not deploy this file: copy the default values of
   `ExternalId` and `SnoozeDBPrincipalArn` from it.
3. Run `terraform apply` in the AWS account whose ID you entered.
4. Return to SnoozeDB and choose "Verify connection". There is no ARN to paste: SnoozeDB finds the
   role from the account ID and the role name.

Keep the SnoozeDB page open until you verify. If you reload it, or go back and continue again,
SnoozeDB creates a new external ID: download the template again, update `external_id` and apply.

## Access modes

| Mode | SnoozeDB can |
|------|--------------|
| `read_only` | Read only. No stop, start, scaling or tag change. |
| `tag_scoped` | Stop, start and scale only the resources tagged `snoozedb:managed=true`. |
| `account_wide` | Stop, start and scale every resource of the selected modules. |

There is no default: you choose the mode.

In both write modes, AWS refuses to stop or scale a resource with one of these tags:

- `snoozedb:enabled=false`
- `env`, `environment`, `stage`, `snoozedb:env`, `snoozedb:environment`, `snoozedb:tag:env` or
  `snoozedb:tag:environment` set to `prod`, `production` or `live`, in any letter case

Starting a database or an instance stays possible, so that one that becomes production while it
sleeps can be woken. On EKS and ECS, AWS uses the same permission to scale up and down, so both are
refused.

SnoozeDB cannot add `snoozedb:managed` itself. AWS can take about a minute to apply a new tag.

To opt a resource in:

```hcl
tags = {
  "snoozedb:managed" = "true"
}
```

SnoozeDB writes classification tags that start with `snoozedb:tag:`, and `snoozedb:env=production`
when you protect a resource. To keep `terraform apply` from removing them, and the production
protection with them, ignore both in your existing AWS provider. Do not ignore the prefix
`snoozedb:`, or Terraform will no longer manage `snoozedb:managed`:

```hcl
provider "aws" {
  ignore_tags {
    keys         = ["snoozedb:env"]
    key_prefixes = ["snoozedb:tag:"]
  }
}
```

Terraform then ignores `snoozedb:env` in your code too: use `env` or `environment` to mark production.

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `access_mode` | `string` | required | `read_only`, `tag_scoped` or `account_wide` |
| `external_id` | `string` | required | External ID of the connection |
| `snoozedb_principal_arn` | `string` | required | The only identity that may assume the role |
| `modules` | `set(string)` | `null` | Permission modules, see below |
| `tags` | `map(string)` | `{}` | Extra tags for the role |

## Outputs

| Name | Description |
|------|-------------|
| `role_arn` | ARN of the role. SnoozeDB does not ask for it |
| `policy_json` | Permissions given to SnoozeDB, for review or policy checks |

## Permission modules

`modules` replaces the default set, it does not add to it. The permissions of each module are in
[policy.json](policy.json).

Always included:

- `rds-management`
- `resource-tagging`

Included by default:

- `eks-management`
- `snapshot-management`
- `cleanup-verification`
- `ec2-management`
- `ec2-recommendations`
- `ebs-recommendations`
- `ami-recommendations`
- `ebs-snapshot-recommendations`
- `eip-recommendations`
- `nat-idle-recommendations`
- `elb-idle-recommendations`
- `vpce-idle-recommendations`
- `ec2-stopped-recommendations`
- `generation-recommendations`
- `burstable-recommendations`
- `extended-support-recommendations`
- `eks-spot-recommendations`
- `s3-recommendations`
- `sagemaker-idle-recommendations`
- `fsx-idle-recommendations`
- `elasticache-recommendations`
- `redshift-idle-recommendations`
- `aurora-snapshot-management`
- `ecr-recommendations`
- `cost-explorer`
- `activity-metrics`

Off by default:

- `lambda-idle-recommendations`
- `ecs-management`
- `redshift-management`
- `rds-reserved-instances`
- `ec2-reserved-instances`
- `savings-plans`

## Moving from CloudFormation

The role name is fixed, because SnoozeDB reads the access mode from the role with that name. A role
created by the CloudFormation stack must therefore be removed first:

1. If the Outputs tab of the stack does not show `AccessMode`, update the stack with the latest
   template from SnoozeDB.
2. Copy `ExternalId`, `TrustedPrincipalArn` and `AccessMode` from the Outputs tab to `external_id`,
   `snoozedb_principal_arn` and `access_mode`. Set `modules` to match your selection in SnoozeDB.
3. Delete the stack, then run `terraform apply`.

SnoozeDB has no access between the last two actions, so do it when no stop or start is scheduled and
no cluster is going to sleep or waking.

## Development

`policy.json` and `tests/all-policies/cases.json` are generated from the SnoozeDB app. Do not edit them
by hand.

```bash
terraform init
terraform test
```

The tests use a mocked AWS provider and need no credentials.

## License

[Apache License 2.0](LICENSE)
