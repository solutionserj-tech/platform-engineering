variable "name" {
  description = "Nombre visible del equipo en GitHub."
  type        = string

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "El nombre del equipo no puede estar vacio."
  }
}

variable "slug" {
  description = "Slug del equipo. Minusculas, ASCII y guion medio (estandar de nomenclatura seccion 3)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", var.slug))
    error_message = "El slug debe ser minusculas ASCII separadas por guion medio, sin espacios ni tildes."
  }
}

variable "description" {
  description = "Proposito del equipo. No incluir datos personales."
  type        = string
  default     = ""
}

variable "privacy" {
  description = "Visibilidad del equipo: secret o closed."
  type        = string
  default     = "closed"

  validation {
    condition     = contains(["secret", "closed"], var.privacy)
    error_message = "privacy debe ser 'secret' o 'closed'."
  }
}

variable "parent_team_id" {
  description = "ID del equipo padre cuando exista jerarquia. null para equipos raiz."
  type        = string
  default     = null
}

variable "maintainers" {
  description = <<-EOT
    Logins GitHub con rol maintainer. Dejar vacio cuando la pertenencia la
    gobierne el IdP via SCIM: en ese modelo la fuente de verdad es el IdP y
    declararla aqui provoca drift permanente (Plan seccion 6).
  EOT
  type        = list(string)
  default     = []
}

variable "members" {
  description = "Logins GitHub con rol member. Mismo criterio que maintainers."
  type        = list(string)
  default     = []
}

variable "manage_membership" {
  description = "Si es true, Terraform gestiona la pertenencia al equipo. Poner false cuando SCIM la administre."
  type        = bool
  default     = false
}
