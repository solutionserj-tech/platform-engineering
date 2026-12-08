# Modulo ruleset - Plan secciones 8 y 10
# Responsabilidad unica: reglas de proteccion de la rama por defecto.

resource "github_repository_ruleset" "this" {
  name        = var.name
  repository  = var.repository
  target      = "branch"
  enforcement = var.enforcement

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  dynamic "bypass_actors" {
    for_each = toset(var.bypass_actor_ids)
    content {
      actor_id    = bypass_actors.value
      actor_type  = "Team"
      bypass_mode = "pull_request"
    }
  }

  rules {
    # Bloqueo de borrado y force push de la rama protegida (Plan seccion 10).
    deletion         = true
    non_fast_forward = true

    required_linear_history = var.require_linear_history

    pull_request {
      required_approving_review_count   = var.required_approving_review_count
      require_code_owner_review         = var.require_code_owner_review
      dismiss_stale_reviews_on_push     = var.dismiss_stale_reviews_on_push
      require_last_push_approval        = true
      required_review_thread_resolution = true
    }

    dynamic "required_status_checks" {
      for_each = length(var.required_status_checks) > 0 ? [1] : []
      content {
        strict_required_status_checks_policy = true

        dynamic "required_check" {
          for_each = toset(var.required_status_checks)
          content {
            context = required_check.value
          }
        }
      }
    }
  }
}
