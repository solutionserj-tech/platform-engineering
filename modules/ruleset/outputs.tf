output "id" {
  description = "ID del ruleset."
  value       = github_repository_ruleset.this.ruleset_id
}

output "name" {
  description = "Nombre del ruleset."
  value       = github_repository_ruleset.this.name
}
