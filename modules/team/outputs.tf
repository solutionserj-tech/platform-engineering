output "id" {
  description = "ID numerico del equipo, para usar en bindings y jerarquias."
  value       = github_team.this.id
}

output "slug" {
  description = "Slug efectivo del equipo en GitHub."
  value       = github_team.this.slug
}

output "node_id" {
  description = "Node ID GraphQL, necesario en actores de bypass de rulesets."
  value       = github_team.this.node_id
}

output "name" {
  description = "Nombre visible del equipo."
  value       = github_team.this.name
}
