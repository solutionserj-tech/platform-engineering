# Pruebas de contrato del modulo ruleset (ST-045).

variables {
  name       = "srj-ecommerce-web-default-branch-protection"
  repository = "srj-ecommerce-web"
}

run "rechaza_cero_aprobaciones" {
  command = plan

  variables {
    required_approving_review_count = 0
  }

  expect_failures = [var.required_approving_review_count]
}

run "rechaza_enforcement_desconocido" {
  command = plan

  variables {
    enforcement = "on"
  }

  expect_failures = [var.enforcement]
}
