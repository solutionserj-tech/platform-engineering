variable "github_organization" {
  description = "Organizacion GitHub piloto aprobada por el negocio (ST-002)."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9]([A-Za-z0-9-]{0,37}[A-Za-z0-9])?$", var.github_organization))
    error_message = "El nombre de organizacion no es valido para GitHub."
  }
}

variable "org_prefix" {
  description = <<-EOT
    Codigo ORG del estandar de nomenclatura (seccion 2). Prefija los nombres
    fisicos de repositorio. PENDIENTE de aprobacion del Architecture Board:
    'srj' es una propuesta derivada de solutionserj-tech, no un valor aprobado.
  EOT
  type        = string
  default     = "srj"

  validation {
    condition     = can(regex("^[a-z0-9]{2,10}$", var.org_prefix))
    error_message = "org_prefix debe ser 2-10 caracteres minusculas ASCII."
  }
}

variable "environment" {
  description = "Entorno del catalogo controlado (estandar de nomenclatura seccion 4)."
  type        = string
  default     = "pilot"

  validation {
    condition     = contains(["local", "dev", "test", "qa", "stg", "prod", "sandbox", "pilot"], var.environment)
    error_message = "environment debe pertenecer al catalogo controlado de entornos."
  }
}

variable "advanced_security_enabled" {
  description = "Activar secret scanning y push protection. Requiere licencia confirmada (ST-003)."
  type        = bool
  default     = false
}

variable "required_status_checks" {
  description = "Checks obligatorios para el merge en los repositorios piloto."
  type        = list(string)
  default     = []
}

variable "manage_team_membership" {
  description = "Gestionar la pertenencia a equipos desde Terraform. Dejar en false si SCIM la administra."
  type        = bool
  default     = false
}

variable "github_app_id" {
  description = "App ID de la GitHub App de automatizacion. null = usar GITHUB_TOKEN (solo bootstrap local)."
  type        = string
  default     = null
}

variable "github_app_installation_id" {
  description = "Installation ID de la GitHub App en la organizacion."
  type        = string
  default     = null
}

variable "github_app_pem" {
  description = "Contenido de la clave privada .pem de la GitHub App."
  type        = string
  default     = null
  sensitive   = true
}

variable "rulesets_enabled" {
  description = <<-EOT
    Gestionar rulesets de rama por defecto. En plan Free los rulesets solo
    estan disponibles en repos publicos: dejar en false si los repos del
    catalogo son privados, o el apply fallara con 403.
  EOT
  type        = bool
  default     = true
}
