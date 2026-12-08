variable "name" {
  description = "Nombre fisico del repositorio, ya resuelto por el adaptador de naming."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", var.name))
    error_message = "El nombre debe ser minusculas ASCII separadas por guion medio (estandar de nomenclatura seccion 3)."
  }

  validation {
    condition     = length(var.name) <= 100
    error_message = "El nombre excede el limite practico de 100 caracteres."
  }
}

variable "description" {
  description = "Descripcion del repositorio. Obligatoria para el baseline de gobierno."
  type        = string

  validation {
    condition     = length(trimspace(var.description)) > 0
    error_message = "Todo repositorio debe tener descripcion (Plan seccion 10)."
  }
}

variable "visibility" {
  description = "Visibilidad del repositorio. Privado por defecto."
  type        = string
  default     = "private"

  validation {
    condition     = contains(["private", "internal", "public"], var.visibility)
    error_message = "visibility debe ser private, internal o public."
  }
}

variable "topics" {
  description = "Topics de clasificacion. El stack anade producto, criticidad y owner."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for t in var.topics : can(regex("^[a-z0-9][a-z0-9-]{0,49}$", t))])
    error_message = "Cada topic debe ser minusculas ASCII, empezar por alfanumerico y no exceder 50 caracteres."
  }
}

variable "default_branch" {
  description = "Nombre de la rama principal."
  type        = string
  default     = "main"
}

variable "auto_init" {
  description = "Inicializa el repositorio con un commit, necesario para que exista la rama por defecto."
  type        = bool
  default     = true
}

variable "vulnerability_alerts" {
  description = "Habilita alertas de vulnerabilidad (Plan seccion 10)."
  type        = bool
  default     = true
}

variable "advanced_security" {
  description = <<-EOT
    Habilita secret scanning y push protection. Requiere licencia de GitHub
    Advanced Security para repositorios privados: dejar en false hasta que
    ST-003 confirme la cobertura contratada (Plan seccion 10).
  EOT
  type        = bool
  default     = false
}

variable "allow_merge_commit" {
  description = "Permite merge commits."
  type        = bool
  default     = false
}

variable "allow_squash_merge" {
  description = "Permite squash merge."
  type        = bool
  default     = true
}

variable "allow_rebase_merge" {
  description = "Permite rebase merge."
  type        = bool
  default     = false
}

variable "delete_branch_on_merge" {
  description = "Borra la rama de origen tras el merge."
  type        = bool
  default     = true
}

variable "has_issues" {
  description = "Habilita issues en el repositorio."
  type        = bool
  default     = true
}

variable "codeowners_content" {
  description = "Contenido de CODEOWNERS. Cadena vacia para no gestionarlo desde Terraform."
  type        = string
  default     = ""
}
