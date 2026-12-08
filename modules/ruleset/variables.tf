variable "name" {
  description = "Nombre del ruleset."
  type        = string
}

variable "repository" {
  description = "Repositorio sobre el que aplica el ruleset."
  type        = string
}

variable "enforcement" {
  description = "Nivel de aplicacion: active, evaluate o disabled."
  type        = string
  default     = "active"

  validation {
    condition     = contains(["active", "evaluate", "disabled"], var.enforcement)
    error_message = "enforcement debe ser active, evaluate o disabled."
  }
}

variable "required_approving_review_count" {
  description = "Numero minimo de aprobaciones en el PR. Ajustar por criticidad."
  type        = number
  default     = 1

  validation {
    condition     = var.required_approving_review_count >= 1 && var.required_approving_review_count <= 6
    error_message = "Se exige al menos una aprobacion y como maximo seis (Plan seccion 10)."
  }
}

variable "require_code_owner_review" {
  description = "Exige revision de CODEOWNERS en rutas sensibles."
  type        = bool
  default     = true
}

variable "dismiss_stale_reviews_on_push" {
  description = "Invalida aprobaciones previas cuando llegan commits nuevos."
  type        = bool
  default     = true
}

variable "require_linear_history" {
  description = "Exige historial lineal en la rama protegida."
  type        = bool
  default     = true
}

variable "required_status_checks" {
  description = "Checks obligatorios antes del merge. Vacio desactiva la regla."
  type        = list(string)
  default     = []
}

variable "bypass_actor_ids" {
  description = <<-EOT
    Node IDs de actores autorizados a saltarse el ruleset. Debe quedar vacio
    salvo excepcion aprobada con justificacion, dueno y vencimiento
    (Plan seccion 9.4).
  EOT
  type        = list(string)
  default     = []
}
