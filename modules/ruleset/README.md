# Modulo `ruleset`

Protege la rama por defecto de un repositorio mediante un repository ruleset.

| Dueno | Platform Engineering / Seguridad |
|---|---|
| Entregable | D06 |
| Historia | ST-043 |

## Controles aplicados

| Control | Regla | Plan |
|---|---|---|
| PR obligatorio | `pull_request` | 10 |
| Revision minima | `required_approving_review_count` | 10 |
| CODEOWNERS | `require_code_owner_review` | 10 |
| Sin force push | `non_fast_forward` | 10 |
| Sin borrado de rama | `deletion` | 10 |
| Historial lineal | `required_linear_history` | — |

## Nota sobre licencias

Los rulesets a nivel de repositorio estan disponibles en repositorios privados
de planes de pago. Verifica la cobertura real con ST-003 antes de fijar la
aceptacion: si no estuvieran disponibles, la alternativa es
`github_branch_protection`, con menos capacidades.

`bypass_actor_ids` debe quedar vacio. Cada actor con bypass es una excepcion que
exige justificacion, dueno y vencimiento.
