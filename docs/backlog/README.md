# Backlog — creado en Jira

Corresponde a la **Fase 7** de la base funcional: el plan fue presentado y
aprobado, y los issues se crearon a partir de `backlog.yaml`.

**Estado: creado en Jira el 2026-12-06.** Proyecto **SPE**
(`ss-platform-engineering`) en `https://uni-team-o65it7c7.atlassian.net`,
claves **SPE-1 a SPE-43**. `backlog.yaml` sigue siendo la fuente de verdad y
ahora lleva la clave real de cada item en su campo `jira`.

## Resumen

| Métrica | Valor |
|---|---|
| Épicas | 10 |
| Historias | 20 |
| Tareas técnicas | 13 |
| Total de issues creados | 43 |
| Story points | 138 |
| Sprints | 4 de 2 semanas |
| Entregables cubiertos | D01–D10 (10 de 10) |

### Distribución por sprint

| Sprint | Semanas | Puntos | Objetivo |
|---|---|---|---|
| S1 — Decisiones y fundaciones | 1–2 | 41 | Gates A y C |
| S2 — Catálogo y módulos | 3–4 | 29 | Gates B y D |
| S3 — CI/CD y baseline | 5–6 | 34 | Pipeline protegido |
| S4 — Piloto y handover | 7–8 | 34 | Gates E y F |

## Épicas

| ID | Épica | Prioridad |
|---|---|---|
| EP-01 | Gobierno: decisiones de plataforma y alcance | P0 |
| EP-02 | Identidad: modelo Enterprise e IdP | P0 |
| EP-03 | Catálogo declarativo y nomenclatura | P0 |
| EP-04 | Fundaciones IaC: provider, state, credenciales | P0 |
| EP-05 | Módulos Terraform reutilizables | P0 |
| EP-06 | CI/CD de IaC con apply aprobado | P0 |
| EP-07 | Baseline de seguridad y gobierno | P0 |
| EP-08 | Piloto de TI | P0 |
| EP-09 | Operación, runbooks y handover | P1 |
| EP-10 | Escala: plantillas para nuevos departamentos | P2 |

## Validaciones aplicadas al backlog

`backlog.yaml` pasa estas comprobaciones estructurales:

- Toda historia cuelga de una épica existente.
- Ninguna dependencia apunta a un item inexistente.
- Ninguna historia depende de otra planificada en un sprint posterior.
- Toda historia tiene `as_a` / `i_want` / `so_that` (formato obligatorio).
- Todo criterio de aceptación está en Given/When/Then y ninguno es vago.
- Todas las estimaciones son Fibonacci.
- No hay títulos duplicados.
- Toda épica tiene al menos una historia.

## Advertencias sobre las estimaciones

- **Los puntos no se convierten a horas.** No hay velocidad histórica del
  equipo, así que 138 puntos no equivalen a ninguna fecha.
- **S1 no está limitado por ingeniería.** Sus 41 puntos son en su mayoría
  decisiones de negocio (EMU vs cuentas personales, licencias, organización
  piloto). Si TI, IAM y Seguridad no se reúnen pronto, el sprint se desliza sin
  que haya nada que programar. Es el riesgo principal del calendario.
- **No se asignan personas ni fechas comprometidas.**
- **Las prioridades son provisionales** hasta que el Sponsor las ratifique.

## Decisiones pendientes que bloquean la creación en Jira

1. **Project Key y sitio de Jira Cloud** — `meta.jira_project_key` y
   `meta.jira_site` están en `PENDIENTE`.
2. **Jerarquía disponible** — si el proyecto no admite el tipo `Epic`, las
   épicas pasan a `Task` con etiqueta, o se usa el nivel que exista.
3. **Campo de estimación** — hay que confirmar que `Story Points` está
   habilitado en el proyecto; no todos los esquemas lo tienen.
4. **Sprints** — requieren un tablero Scrum. Si el proyecto es Kanban, los
   cuatro sprints se convierten en etiquetas o en versiones.

## Cómo se crearon los issues

Ejecutado el 2026-12-06 sobre el proyecto SPE:

1. Se consultó el proyecto: tipos de issue, campos disponibles y jerarquía.
2. Se comprobó con JQL que el proyecto estaba vacío (0 issues, sin duplicados).
3. Se crearon las 10 épicas → SPE-1 a SPE-10.
4. Se crearon 20 historias y 13 tareas enlazadas a su épica por el campo
   `parent` → SPE-11 a SPE-43.
5. Se asignaron puntos en `Story point estimate` y etiquetas de ID de backlog,
   sprint, prioridad, entregable y tema.
6. Se registraron las 41 dependencias `depends_on` como vínculos **Blocks**.
7. Se verificó por JQL: 43 issues, 138 puntos, 0 sin padre, 0 sin estimación,
   y 41/29/34/34 puntos por sprint, coincidiendo con este backlog.

### Desviaciones del plan original

- **Prioridad**: el proyecto SPE es team-managed y no expone el campo
  `priority`. P0/P1/P2 se registraron como etiqueta y en la descripción.
- **Sprints**: asignar el campo `Sprint` exige crear los sprints en el tablero,
  que el conector MCP no permite. S1–S4 se registraron como etiqueta; al abrir
  los sprints en el tablero basta filtrar por ellas para moverlos.
