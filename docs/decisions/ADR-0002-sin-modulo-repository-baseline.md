# ADR-0002 - El baseline vive en el modulo repository, no en un modulo aparte

- Estado: aceptada
- Fecha: 2026-12-06
- Relacionado: ST-041, ST-043, plan seccion 8

## Contexto

La seccion 8 del plan lista cinco modulos minimos: `team`, `repository`,
`team_repository_access`, `ruleset` y `repository_baseline`.

En el provider `integrations/github`, los ajustes del baseline (visibilidad,
alertas de vulnerabilidad, politicas de merge, topics) son **atributos del
recurso `github_repository`**, no recursos independientes.

## Decision

Se implementan cuatro modulos. El contenido previsto para `repository_baseline`
se integra en `repository`.

## Motivo

Dos modulos que escriben atributos del mismo recurso o bien se pisan el state o
bien obligan a partir el recurso artificialmente. La base tecnica de Terraform
(seccion 12, antipatrones) advierte contra dependencias ocultas entre modulos.

Lo que si es un recurso aparte, las reglas de rama, sigue en su propio modulo
`ruleset`, que es donde la separacion aporta valor real: Seguridad puede
revisarlo de forma aislada.

## Consecuencias

- El entregable D06 se cubre entre `repository` (ajustes del recurso) y
  `ruleset` (reglas de rama). Hay que reflejarlo al aceptar D06.
- Si en el futuro aparecen ajustes de baseline como recursos independientes
  (por ejemplo configuraciones de organizacion aplicadas por repositorio),
  se reevaluara esta decision.
