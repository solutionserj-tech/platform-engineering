# ADR-0003 - Pertenencia a equipos y `create_default_maintainer`

- Estado: aceptada con revision pendiente
- Fecha: 2026-12-06
- Relacionado: ST-040, ST-011

## Contexto

El modulo `team` usa `create_default_maintainer = false`. El provider
`integrations/github` 6.13 marca ese argumento como **deprecado** y recomienda
gestionar la pertenencia con `github_team_members`.

`terraform validate` emite el aviso en cada ejecucion.

## Decision

Se mantiene el argumento y se documenta el aviso.

## Motivo

Con el argumento en su valor por defecto, la identidad que crea el equipo queda
como maintainer del mismo. Esa identidad es la GitHub App de automatizacion, a
la que el plan exige permisos minimos (seccion 7). Quitar el argumento para
silenciar un aviso introduciria una regresion de seguridad real: la
automatizacion acumularia rol de maintainer en todos los equipos.

La alternativa, `github_team_members` con lista vacia, solo existe cuando
`manage_membership = true`, y ese modo esta desaconsejado mientras SCIM
gobierne la pertenencia: produciria drift en cada refresh.

## Consecuencias

- `terraform validate` mostrara un aviso de deprecacion. Es esperado y **no**
  debe tratarse como fallo de CI.
- Al subir el provider a la version mayor que elimine el argumento, hay que
  rehacer esta decision. Es un punto obligado de revision antes de ese upgrade.
- Revisar en ST-011, cuando se conozca el modelo de identidad definitivo: con
  EMU y SCIM la pertenencia no se gestiona desde Terraform en ningun caso.
