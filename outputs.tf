output "role_arn" {
  description = "ARN of the role, to paste in SnoozeDB."
  value       = aws_iam_role.snoozedb.arn

  # The connection check needs the permissions, not only the role.
  depends_on = [aws_iam_role_policy.snoozedb]
}

output "policy_json" {
  description = "Permissions given to SnoozeDB, for review or policy checks."
  value       = local.policy
}
