terraform {
  required_version = ">= 1.6.0, < 2.0.0"

  required_providers {
    github = {
      source = "integrations/github"
      # Version acotada y validada por el equipo. Revisar el changelog antes
      # de subir de minor (Plan seccion 18).
      version = "~> 6.6"
    }
  }
}
