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
