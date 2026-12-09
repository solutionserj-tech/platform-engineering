# Stack del piloto - Plan secciones 7 y 11 (fase 5)
#
# Regla de dependencia (base tecnica Terraform, seccion 2): el stack conoce los
# modulos y sus outputs; los modulos no leen nada del stack.

module "team" {
  source   = "../../modules/team"
  for_each = local.teams

  name              = each.value.name
  slug              = each.value.slug
  description       = lookup(each.value, "description", "")
  privacy           = lookup(each.value, "privacy", "closed")
  maintainers       = lookup(each.value, "maintainers", [])
  members           = lookup(each.value, "members", [])
  manage_membership = var.manage_team_membership

  # Jerarquia de equipos no soportada en el piloto: referenciar
  # module.team[...] dentro del propio bloque crearia un ciclo. Los equipos
  # anidados entran con la expansion (ST-090).
  parent_team_id = null
}

module "repository" {
  source   = "../../modules/repository"
  for_each = local.repositories

  name        = each.value.physical_name
  description = each.value.description
  visibility  = lookup(each.value, "visibility", "private")
  topics      = each.value.effective_topics

  advanced_security  = var.advanced_security_enabled
  codeowners_content = local.codeowners[each.key]
}

module "team_repository_access" {
  source   = "../../modules/team-repository-access"
  for_each = local.bindings

  team_id    = module.team[each.value.team_id].id
  repository = module.repository[each.value.repository].name
  permission = each.value.permission
}

module "ruleset" {
  source = "../../modules/ruleset"
  # En plan Free los rulesets solo existen en repos publicos: con
  # rulesets_enabled = false no se gestionan (ver docs/setup-plan-free.md).
  for_each = var.rulesets_enabled ? local.repositories : {}

  name       = format("%s-default-branch-protection", each.value.physical_name)
  repository = module.repository[each.key].name

  # Criticidad tier-1 exige dos aprobaciones; el resto, una (Plan seccion 10:
  # revision ajustada a criticidad).
  required_approving_review_count = lookup(each.value, "criticality", "tier-3") == "tier-1" ? 2 : 1

  require_code_owner_review = true
  required_status_checks    = var.required_status_checks

  # Sin actores de bypass: cada uno seria una excepcion documentada.
  bypass_actor_ids = []
}
