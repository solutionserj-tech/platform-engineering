# Platform Engineering — plano de control GitHub como código

Implementación del **MVP de Platform Engineering** descrito en
`Plan_MVP_Platform_Engineering_GitHub_Enterprise.pdf` v1.0: administración
declarativa de equipos, repositorios, permisos y controles de ingeniería sobre
GitHub Enterprise Cloud mediante Terraform.

> **Estado: andamiaje validado, sin ejecutar contra GitHub.** Nada se ha
> aplicado a ninguna organización real. Ver [Antes de aplicar](#antes-de-aplicar).

## Estructura

```
platform-engineering/
├── catalog/              Fuente de verdad: departamentos, equipos, productos,
│                         repositorios y bindings de acceso
├── schemas/              JSON Schema del catálogo (ayuda al editor)
├── scripts/              validate_catalog.py: validación normativa en CI
├── modules/              Módulos reutilizables (una responsabilidad cada uno)
│   ├── team/
│   ├── repository/
│   ├── team-repository-access/
│   └── ruleset/
├── environments/pilot/   Capa de composición: lee el catálogo y llama módulos
├── tests/                Pruebas de mutación del validador
├── docs/
│   ├── backlog/          Backlog propuesto para Jira (épicas, historias, sprints)
│   ├── decisions/        ADR: decisiones con sus consecuencias
│   ├── manual-operacion.md  Configuración en GitHub, runbooks y auditorías
│   └── naming.md         Adaptador del estándar de nomenclatura
└── .github/workflows/    CI de PR y CD de apply con aprobación
```

La regla de dependencia es unidireccional: **el stack conoce los módulos; los
módulos no leen nada del stack**. Su contrato son variables, outputs y
providers.

## Flujo de trabajo

El alta de un repositorio sigue el flujo de la sección 9.1 del plan:

```
catálogo (PR) → validación de esquema y naming → terraform plan
   → revisión humana → aprobación de entorno → apply → verificación
```

Para añadir un repositorio **no se toca código Terraform**: se añade una
entrada en `catalog/repositories.yaml` y su binding en
`catalog/access-bindings.yaml`.

## Verificación local

```bash
# 1. Catálogo: esquema, naming, duplicados, integridad referencial
python scripts/validate_catalog.py --catalog catalog

# 2. Pruebas del propio validador (mutación)
python tests/test_catalog_validator.py

# 3. Formato y validez del HCL
terraform fmt -check -recursive
cd environments/pilot && terraform init -backend=false && terraform validate

# 4. Contratos de los módulos
for m in modules/*/; do (cd "$m" && terraform init -backend=false && terraform test); done
```

Requisitos: Terraform >= 1.6 < 2.0 y Python 3.12 con `pyyaml`.

## Estado de verificación

| Comprobación | Resultado |
|---|---|
| `terraform fmt -recursive` | sin cambios pendientes |
| `terraform validate` (stack piloto) | válido |
| `terraform validate` (4 módulos aislados) | 4/4 válidos |
| `terraform test` (contratos de variables) | 12/12 pasan |
| Validador de catálogo sobre el catálogo real | pasa |
| Pruebas de mutación del validador | 15/15 detectan el defecto |
| `terraform plan` contra GitHub | **no ejecutado** |

## Antes de aplicar

Este repositorio **no debe aplicarse** hasta cerrar lo siguiente. Cada punto
corresponde a una historia del backlog.

| Bloqueo | Historia | Por qué bloquea |
|---|---|---|
| Código ORG `srj` sin aprobar | ST-022 / ADR-0001 | Cambiarlo tras crear repos implica renombrarlos |
| Organización piloto sin confirmar | ST-002 | `github_organization` no tiene valor real |
| Modelo EMU vs cuentas personales | ST-010 | Condiciona la gestión de pertenencia a equipos |
| GitHub App de automatización | ST-032 | No hay identidad con permisos mínimos |
| Backend remoto del state | ST-031 | `backend "s3" {}` está sin configurar |
| Licencia de Advanced Security | ST-003 | `advanced_security_enabled` está en `false` |
| Entornos `pilot-plan` y `pilot-apply` | ST-051 | Sin required reviewers, el apply no tiene aprobación |

El último punto merece énfasis: **el workflow de apply no crea por sí solo el
control de aprobación**. Depende de que el entorno `pilot-apply` esté
configurado en GitHub con revisores obligatorios. Sin eso, el `apply` se
ejecuta sin que nadie lo apruebe.

## Manual de operación

[docs/manual-operacion.md](docs/manual-operacion.md) es la guía de uso: qué
configurar en GitHub antes del primer `apply` (ajustes de organización, GitHub
App, backend de state, secretos y entornos protegidos), los runbooks de alta,
cambio, baja y excepción, qué revisar de forma periódica, diagnóstico de los
fallos conocidos y qué queda por implementar.

Si la organización está en **plan Free**, sigue
[docs/setup-plan-free.md](docs/setup-plan-free.md): pasos exactos de puesta en
marcha y qué limita ese plan.

## Documentos de referencia

| Documento | Uso aquí |
|---|---|
| Plan MVP Platform Engineering v1.0 | Alcance, fases, entregables, pruebas obligatorias |
| Base funcional Senior Product Engineering / Jira | Método de construcción del backlog |
| Base técnica Enterprise Senior · Terraform IaC | Contratos de módulo, pipeline, antipatrones |
| Estándar corporativo de nomenclatura v1.0 | Nombres, catálogos controlados, metadatos |

## Decisiones registradas

- [ADR-0001](docs/decisions/ADR-0001-codigo-org-y-nombres-de-repositorio.md) — Código ORG y nombres de repositorio *(pendiente de aprobación)*
- [ADR-0002](docs/decisions/ADR-0002-sin-modulo-repository-baseline.md) — El baseline vive en `repository`, no en un módulo aparte
- [ADR-0003](docs/decisions/ADR-0003-pertenencia-a-equipos-y-atributo-deprecado.md) — Pertenencia a equipos y `create_default_maintainer`
