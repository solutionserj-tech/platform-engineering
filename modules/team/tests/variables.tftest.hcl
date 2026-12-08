# Pruebas de contrato del modulo team (ST-045).
# Solo casos de fallo de validacion: se ejecutan sin credenciales porque
# Terraform evalua las variables antes de configurar el provider.

variables {
  name = "Platform Engineering"
  slug = "platform-engineering"
}

run "rechaza_slug_con_mayusculas_y_guion_bajo" {
  command = plan

  variables {
    slug = "Platform_Engineering"
  }

  expect_failures = [var.slug]
}

run "rechaza_slug_con_espacios" {
  command = plan

  variables {
    slug = "platform engineering"
  }

  expect_failures = [var.slug]
}

run "rechaza_nombre_vacio" {
  command = plan

  variables {
    name = "   "
  }

  expect_failures = [var.name]
}

run "rechaza_privacy_fuera_del_enum" {
  command = plan

  variables {
    privacy = "public"
  }

  expect_failures = [var.privacy]
}
