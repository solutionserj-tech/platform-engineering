# Modulo team - Plan seccion 8
# Responsabilidad unica: crear un GitHub Team y, opcionalmente, su pertenencia.
# No crea repositorios ni permisos: eso es team-repository-access.

resource "github_team" "this" {
  name           = var.name
  description    = var.description
  privacy        = var.privacy
  parent_team_id = var.parent_team_id

  # El equipo lo crea la automatizacion; no debe quedar como maintainer.
  create_default_maintainer = false

  # GitHub no acepta el slug como argumento: lo deriva del nombre. El slug del
  # catalogo es el que usan CODEOWNERS y las menciones, asi que debe coincidir
  # con el derivado o esas referencias apuntarian a un equipo inexistente.
  lifecycle {
    precondition {
      condition     = var.slug == trim(replace(lower(var.name), "/[^a-z0-9]+/", "-"), "-")
      error_message = "El slug '${var.slug}' no coincide con el que GitHub deriva del nombre '${var.name}'. Ajusta name o slug en catalog/teams.yaml."
    }
    postcondition {
      condition     = self.slug == var.slug
      error_message = "GitHub asigno el slug '${self.slug}' en lugar de '${var.slug}'."
    }
  }
}

resource "github_team_members" "this" {
  count = var.manage_membership ? 1 : 0

  team_id = github_team.this.id

  dynamic "members" {
    for_each = toset(var.maintainers)
    content {
      username = members.value
      role     = "maintainer"
    }
  }

  dynamic "members" {
    for_each = toset(var.members)
    content {
      username = members.value
      role     = "member"
    }
  }
}
