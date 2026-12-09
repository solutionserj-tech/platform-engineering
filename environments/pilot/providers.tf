provider "github" {
  owner = var.github_organization

  # Autenticacion por GitHub App con permisos minimos (Plan seccion 7).
  # Las credenciales llegan del gestor de secretos como TF_VAR_* en el
  # pipeline; nunca se declaran en tfvars ni se versionan:
  #   TF_VAR_github_app_id, TF_VAR_github_app_installation_id,
  #   TF_VAR_github_app_pem
  #
  # Sin github_app_id (bootstrap manual en local) el provider usa GITHUB_TOKEN.
  dynamic "app_auth" {
    for_each = var.github_app_id == null ? [] : [1]
    content {
      id              = var.github_app_id
      installation_id = var.github_app_installation_id
      pem_file        = var.github_app_pem
    }
  }
}
