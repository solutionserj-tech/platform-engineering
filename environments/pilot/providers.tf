provider "github" {
  owner = var.github_organization

  # Autenticacion por GitHub App con permisos minimos (Plan seccion 7).
  # Las credenciales llegan del gestor de secretos via variables de entorno en
  # el pipeline; nunca se declaran en tfvars ni se versionan.
  #
  # Variables esperadas en CI:
  #   GITHUB_APP_ID, GITHUB_APP_INSTALLATION_ID, GITHUB_APP_PEM_FILE
  # Alternativa de arranque (solo para el bootstrap manual):
  #   GITHUB_TOKEN
}
