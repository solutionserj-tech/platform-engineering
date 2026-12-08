# Capa de composicion: lee el catalogo declarativo y lo traduce a entradas de
# modulo. Aqui vive el adaptador de naming (estandar de nomenclatura seccion 2):
# identidad logica en el catalogo, nombre fisico generado aqui.

locals {
  catalog_path = "${path.module}/../../catalog"

  departments = {
    for d in yamldecode(file("${local.catalog_path}/departments.yaml")).departments :
    d.id => d
  }

  # Solo se materializan los equipos activos.
  teams = {
    for t in yamldecode(file("${local.catalog_path}/teams.yaml")).teams :
    t.id => t
    if lookup(t, "status", "active") == "active"
  }

  products = {
    for p in yamldecode(file("${local.catalog_path}/products.yaml")).products :
    p.id => p
  }

  # Los repositorios retirados no se gestionan; los deprecated si, para poder
  # archivarlos de forma controlada (Plan seccion 9.3).
  repositories_raw = {
    for r in yamldecode(file("${local.catalog_path}/repositories.yaml")).repositories :
    r.name => r
    if lookup(r, "lifecycle", "active") != "retired"
  }

  # Adaptador de naming: logical_id -> nombre fisico.
  repositories = {
    for name, r in local.repositories_raw :
    name => merge(r, {
      logical_id    = format("%s.%s.%s", var.org_prefix, r.product_id, r.name)
      physical_name = lookup(r, "name_override", format("%s-%s", var.org_prefix, r.name))

      # Topics del catalogo mas los metadatos obligatorios de gobierno
      # (estandar de nomenclatura seccion 11).
      effective_topics = distinct(concat(
        lookup(r, "topics", []),
        [
          lookup(r, "criticality", "tier-3"),
          format("product-%s", r.product_id),
          format("owner-%s", r.owner_team),
          format("env-%s", var.environment),
          "managed-by-terraform",
        ]
      ))
    })
  }

  bindings = {
    for b in yamldecode(file("${local.catalog_path}/access-bindings.yaml")).access_bindings :
    format("%s:%s", b.team_id, b.repository) => b
  }

  # CODEOWNERS derivado del owner_team declarado en el catalogo.
  codeowners = {
    for name, r in local.repositories :
    name => format("# Gestionado por Terraform desde catalog/repositories.yaml\n# Owner declarado: %s\n*       @%s/%s\n",
      r.owner_team,
      var.github_organization,
      local.teams[r.owner_team].slug
    )
  }
}
