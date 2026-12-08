# Modulo `repository`

Crea un repositorio GitHub con el baseline de configuracion del plan (seccion 10).

| Dueno | Platform Engineering |
|---|---|
| Entregables | D04, D06 |
| Historia | ST-041 |

## Uso

```hcl
module "repo_web" {
  source = "../../modules/repository"

  name        = "srj-ecommerce-web"
  description = "Storefront web del producto E-commerce."
  visibility  = "private"
  topics      = ["ecommerce", "web", "tier-1"]
}
```

## Defaults seguros

| Ajuste | Valor | Motivo |
|---|---|---|
| `visibility` | `private` | Plan 10: privado por defecto, publicar solo con aprobacion. |
| `archive_on_destroy` | `true` | Un destroy archiva en vez de borrar. |
| `vulnerability_alerts` | `true` | Plan 10. |
| `delete_branch_on_merge` | `true` | Higiene de ramas. |
| `allow_merge_commit` | `false` | Historial lineal por defecto. |
| `advanced_security` | `false` | No asumir licencia; activar tras ST-003. |

## Notas

- `archive_on_destroy` protege contra borrado accidental pero **no** impide el
  archivado. El guardrail duro vive en el workflow de apply, que exige
  aprobacion de entorno protegido.
- Las reglas de rama no estan aqui: usa el modulo `ruleset`.
