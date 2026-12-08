variable "team_id" {
  description = "ID o slug del equipo que recibe el acceso."
  type        = string
}

variable "repository" {
  description = "Nombre del repositorio destino."
  type        = string
}

variable "permission" {
  description = <<-EOT
    Permiso efectivo del equipo sobre el repositorio.
    pull = Read, triage = Triage, push = Write, maintain = Maintain, admin = Admin.
    Plan seccion 6: minimo privilegio y sin elevar por titulo del rol.
  EOT
  type        = string

  validation {
    condition     = contains(["pull", "triage", "push", "maintain", "admin"], var.permission)
    error_message = "permission debe ser pull, triage, push, maintain o admin."
  }
}
