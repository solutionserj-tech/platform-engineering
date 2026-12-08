output "name" {
  description = "Nombre del repositorio."
  value       = github_repository.this.name
}

output "full_name" {
  description = "Nombre completo owner/repo."
  value       = github_repository.this.full_name
}

output "node_id" {
  description = "Node ID GraphQL del repositorio."
  value       = github_repository.this.node_id
}

output "html_url" {
  description = "URL del repositorio."
  value       = github_repository.this.html_url
}

output "default_branch" {
  description = "Rama principal efectiva."
  value       = var.default_branch
}
