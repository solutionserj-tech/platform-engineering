# Modulo `team-repository-access`

Vincula un equipo con un repositorio y un permiso.

| Dueno | Platform Engineering |
|---|---|
| Entregable | D05 |
| Historia | ST-042 |

## Uso

```hcl
module "binding" {
  source = "../../modules/team-repository-access"

  team_id    = module.team_ecommerce.id
  repository = module.repo_web.name
  permission = "push"
}
```

## Mapa de permisos

| Rol de negocio | Permiso orientativo | Control |
|---|---|---|
| Tech Lead | `maintain` o `push` | CODEOWNERS y revision |
| Developer | `push` | PR requerido, sin bypass |
| QA Engineer | `triage` o `push` | No elevar por titulo del rol |
| Product Owner | `pull` | No necesita escritura |
| Security | `pull` + capacidades especificas | Acceso minimo necesario |

Eliminar el binding del catalogo revoca el acceso en el siguiente apply.
