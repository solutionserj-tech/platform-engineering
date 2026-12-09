# Modulo `team`

Crea un GitHub Team. Responsabilidad unica (base tecnica Terraform, seccion 4).

| Dueno | Platform Engineering |
|---|---|
| Entregable | D03 |
| Historia | ST-040 |

## Uso

```hcl
module "team_platform" {
  source = "../../modules/team"

  name        = "Platform Engineering"
  slug        = "platform-engineering"
  description = "Opera la plataforma IaC y los estandares."
  privacy     = "closed"
}
```

## Inputs

| Nombre | Tipo | Default | Descripcion |
|---|---|---|---|
| `name` | string | — | Nombre visible del equipo. |
| `slug` | string | — | Slug esperado. GitHub lo deriva del nombre, asi que debe coincidir con `name` en minusculas y con guiones; el modulo lo comprueba antes y despues de crear el equipo. |
| `description` | string | `""` | Proposito del equipo. |
| `privacy` | string | `closed` | `secret` o `closed`. |
| `parent_team_id` | string | `null` | Equipo padre. |
| `maintainers` | list(string) | `[]` | Solo si `manage_membership = true`. |
| `members` | list(string) | `[]` | Solo si `manage_membership = true`. |
| `manage_membership` | bool | `false` | Dejar en `false` cuando SCIM gobierne la pertenencia. |

## Outputs

`id`, `slug`, `node_id`, `name`.

## Notas

- `create_default_maintainer = false`: la identidad de automatizacion no debe
  quedar como maintainer del equipo que crea.
- Con EMU y SCIM, la pertenencia la gobierna el IdP. Gestionarla aqui a la vez
  produce drift en cada refresh.
