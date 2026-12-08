output "teams" {
  description = "Equipos gestionados, para verificacion posterior."
  value = {
    for k, m in module.team : k => {
      id   = m.id
      slug = m.slug
    }
  }
}

output "repositories" {
  description = "Repositorios gestionados y su nombre fisico."
  value = {
    for k, m in module.repository : k => {
      name     = m.name
      url      = m.html_url
      logical  = local.repositories[k].logical_id
      owner    = local.repositories[k].owner_team
      product  = local.repositories[k].product_id
      critical = lookup(local.repositories[k], "criticality", "tier-3")
    }
  }
}

output "access_bindings" {
  description = "Permisos efectivos aplicados, base de la prueba de minimo privilegio (ST-061)."
  value = {
    for k, m in module.team_repository_access : k => m.permission
  }
}

output "catalog_summary" {
  description = "Resumen del catalogo materializado."
  value = {
    departments  = length(local.departments)
    teams        = length(local.teams)
    products     = length(local.products)
    repositories = length(local.repositories)
    bindings     = length(local.bindings)
  }
}
