output "id" {
  description = "Identificador del binding."
  value       = github_team_repository.this.id
}

output "permission" {
  description = "Permiso aplicado, para verificacion en pruebas."
  value       = github_team_repository.this.permission
}
