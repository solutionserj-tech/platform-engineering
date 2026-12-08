# Pruebas de contrato del modulo team-repository-access (ST-045).
# El permiso es el control de minimo privilegio: su validacion es critica.

variables {
  team_id    = "1"
  repository = "srj-ecommerce-web"
  permission = "push"
}

run "rechaza_permiso_inexistente_en_github" {
  command = plan

  variables {
    permission = "write"
  }

  expect_failures = [var.permission]
}

run "rechaza_permiso_vacio" {
  command = plan

  variables {
    permission = ""
  }

  expect_failures = [var.permission]
}
