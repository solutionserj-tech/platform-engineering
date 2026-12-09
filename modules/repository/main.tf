# Modulo repository - Plan secciones 8 y 10
#
# Responsabilidad: crear el repositorio y aplicar el baseline de configuracion
# que vive en el propio recurso (visibilidad, merges, alertas, topics).
#
# DESVIACION DOCUMENTADA respecto a la seccion 8 del plan: no existe un modulo
# 'repository-baseline' separado. Los ajustes del baseline son atributos del
# mismo recurso github_repository, asi que separarlos obligaria a dos modulos
# compitiendo por un unico recurso. Las reglas de rama, que si son recursos
# distintos, viven en el modulo 'ruleset'. Ver docs/decisions/ADR-0002.

resource "github_repository" "this" {
  # Supresiones de Checkov justificadas (analisis estatico, no ve el stack):
  # checkov:skip=CKV_GIT_1:La visibilidad se declara por repositorio en catalog/repositories.yaml (por defecto private en environments/pilot/main.tf); el modulo no puede fijarla.
  # checkov:skip=CKV2_GIT_1:La proteccion de rama vive en el modulo ruleset (ADR-0002), que Checkov no relaciona; en plan Free se desactiva para repos privados (docs/setup-plan-free.md).
  name        = var.name
  description = var.description
  visibility  = var.visibility
  topics      = var.topics

  has_issues   = var.has_issues
  has_wiki     = false
  has_projects = false

  allow_merge_commit     = var.allow_merge_commit
  allow_squash_merge     = var.allow_squash_merge
  allow_rebase_merge     = var.allow_rebase_merge
  delete_branch_on_merge = var.delete_branch_on_merge

  vulnerability_alerts = var.vulnerability_alerts

  auto_init = var.auto_init

  # Guardrail contra destroy accidental (Plan seccion 15, riesgo 'Destroy accidental').
  # Un destroy archiva el repositorio en lugar de eliminarlo.
  archive_on_destroy = true

  dynamic "security_and_analysis" {
    for_each = var.advanced_security ? [1] : []
    content {
      secret_scanning {
        status = "enabled"
      }
      secret_scanning_push_protection {
        status = "enabled"
      }
    }
  }

  lifecycle {
    # auto_init solo importa en la creacion; ignorarlo evita recreaciones.
    ignore_changes = [auto_init]
  }
}

resource "github_branch_default" "this" {
  repository = github_repository.this.name
  branch     = var.default_branch

  depends_on = [github_repository.this]
}

resource "github_repository_file" "codeowners" {
  count = length(trimspace(var.codeowners_content)) > 0 ? 1 : 0

  repository          = github_repository.this.name
  branch              = var.default_branch
  file                = ".github/CODEOWNERS"
  content             = var.codeowners_content
  commit_message      = "chore: baseline CODEOWNERS gestionado por Terraform"
  overwrite_on_create = true

  depends_on = [github_branch_default.this]
}
