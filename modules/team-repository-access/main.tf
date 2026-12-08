# Modulo team-repository-access - Plan secciones 6 y 8
# Responsabilidad unica: vincular un equipo con un repositorio y un permiso.
# El binding es la unica forma declarada de conceder acceso: los grants
# individuales son excepciones y se tramitan segun el Plan seccion 9.4.

resource "github_team_repository" "this" {
  team_id    = var.team_id
  repository = var.repository
  permission = var.permission
}
