# ADR-0001 - Codigo ORG y nombres de repositorio

- Estado: **propuesta, pendiente de Architecture Board**
- Fecha: 2026-12-06
- Relacionado: ST-022, estandar de nomenclatura secciones 2, 3 y 5

## Contexto

El plan del MVP y el estandar corporativo de nomenclatura no coinciden en como
nombrar los repositorios.

| Fuente | Patron | Ejemplo |
|---|---|---|
| Plan MVP, seccion 8 | nombre libre | `github-platform-iac`, `ecommerce-web` |
| Estandar de nomenclatura, seccion 5 | `<org>-<system>-<component>` | `ayni-customer-web` |

El estandar es posterior (19 nov 2026) y de alcance corporativo; el plan es
especifico del MVP. Ademas, el estandar exige un ORG "identificador aprobado",
y para solutionserj-tech no existe uno.

## Decision

1. Prevalece el estandar corporativo: los repositorios nuevos se nombran
   `<org_prefix>-<system>-<component>`.
2. El catalogo guarda el **identificador logico** (`ecommerce-web`) y el stack
   genera el **nombre fisico** (`srj-ecommerce-web`) mediante el adaptador de
   naming en `environments/pilot/locals.tf`. Asi se cumple la separacion entre
   identidad logica y nombre fisico que pide la seccion 2 del estandar.
3. `org_prefix` se declara como variable con valor propuesto `srj`.
   **No es un valor aprobado**: deriva de `solutionserj-tech` y necesita que el
   Architecture Board lo ratifique o lo sustituya. Cambiarlo despues de crear
   repositorios implica renombrados, que el estandar desaconseja (seccion 13).
4. El campo `name_override` permite excepciones, que exigen justificacion,
   dueno y vencimiento segun el proceso de la seccion 13 del estandar.

## Consecuencias

- Este mismo repositorio, `solutionserj-tech/platform-engineering`, no cumple el
  patron. No se renombra: el estandar desaconseja renombrar activos productivos
  y la fase 5 de su plan de adopcion prioriza activos nuevos. Queda registrado
  como excepcion a revisar.
- La decision sobre `org_prefix` bloquea la creacion de repositorios reales.
  Mientras no se ratifique, el piloto solo debe ejecutar `plan`, nunca `apply`.
