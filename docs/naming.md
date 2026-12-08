# Adaptador de nomenclatura

Implementa el estandar corporativo (secciones 2 a 5) sobre el plano GitHub.

## Identidad logica frente a nombre fisico

El catalogo guarda la identidad logica. El stack genera el nombre fisico. Nunca
se escribe un nombre fisico a mano en el catalogo salvo excepcion aprobada.

| Concepto | Donde vive | Ejemplo |
|---|---|---|
| ID logico de repositorio | `catalog/repositories.yaml`, campo `name` | `ecommerce-web` |
| ID logico completo | generado en `locals.tf` | `srj.ecommerce.ecommerce-web` |
| Nombre fisico | generado en `locals.tf` | `srj-ecommerce-web` |
| Excepcion | `name_override` | requiere aprobacion |

## Reglas aplicadas automaticamente

El validador `scripts/validate_catalog.py` rechaza el catalogo si se incumplen:

| Regla | Estandar | Comprobacion |
|---|---|---|
| Minusculas ASCII con guion medio | seccion 3 | regex `^[a-z0-9]+(-[a-z0-9]+)*$` |
| Sin espacios, tildes ni emojis | seccion 3 | mismo regex |
| Entorno del catalogo controlado | seccion 4 | enum `local,dev,test,qa,stg,prod,sandbox,pilot` |
| Criticidad del catalogo controlado | seccion 4 | enum `tier-1,tier-2,tier-3` |
| Clasificacion de datos | seccion 4 | enum `public,internal,confidential,restricted` |
| Lifecycle | seccion 4 | enum `active,deprecated,retired,planned` |
| Sin PII ni secretos en nombres | secciones 3 y 10 | patrones de correo, token y credencial |

## Metadatos obligatorios

El estandar (seccion 11) exige un conjunto minimo de metadatos. En GitHub no
existen tags de recurso, asi que se materializan como **topics** del
repositorio, generados en `locals.tf`:

| Clave del estandar | Topic generado |
|---|---|
| `criticality` | `tier-1`, `tier-2`, `tier-3` |
| `system` / producto | `product-<product_id>` |
| `owner` | `owner-<owner_team>` |
| `environment` | `env-<environment>` |
| `managed-by` | `managed-by-terraform` |

`repository`, `domain`, `cost-center` y `data-classification` viven en el
catalogo, no en topics: GitHub limita los topics a 20 por repositorio y a
caracteres restringidos, y duplicar datos que cambian a menudo dentro del
nombre o de las etiquetas es justo lo que el estandar desaconseja (seccion 11).

## Nombres de workflow

El estandar (seccion 5) pide `ci-<repo>-validate` y `cd-<system>-<env>-deploy`.
Aplicado:

| Archivo | Nombre |
|---|---|
| `terraform-pr.yml` | `ci-platform-engineering-validate` |
| `terraform-apply.yml` | `cd-platform-engineering-pilot-apply` |

## Pendiente

El codigo ORG (`srj`) no esta aprobado. Ver ADR-0001.
