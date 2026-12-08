# Pruebas de contrato del modulo repository (ST-045).

variables {
  name        = "srj-ecommerce-web"
  description = "Storefront web del producto E-commerce."
}

run "rechaza_nombre_que_incumple_nomenclatura" {
  command = plan

  variables {
    name = "SRJ_Ecommerce_Web"
  }

  expect_failures = [var.name]
}

run "rechaza_descripcion_vacia" {
  command = plan

  variables {
    description = "  "
  }

  expect_failures = [var.description]
}

run "rechaza_visibilidad_desconocida" {
  command = plan

  variables {
    visibility = "secreto"
  }

  expect_failures = [var.visibility]
}

run "rechaza_topic_con_mayusculas" {
  command = plan

  variables {
    topics = ["Ecommerce"]
  }

  expect_failures = [var.topics]
}
