# Manual de operación

Manual de uso del plano de control GitHub. Cubre qué configurar en GitHub antes
del primer `apply`, cómo operar el día a día, qué revisar de forma periódica y
qué queda por implementar.

> Este documento es el entregable de **SPE-40** (runbooks de alta, cambio, baja,
> excepción y recuperación). Mientras el piloto no se ejecute contra GitHub, las
> secciones marcadas con **[no ejecutado]** describen el procedimiento previsto,
> no uno ya probado.

**Índice**

1. [Qué es y qué no es esto](#1-qué-es-y-qué-no-es-esto)
2. [Requisitos previos](#2-requisitos-previos)
3. [Configuración inicial en GitHub](#3-configuración-inicial-en-github)
4. [Operación diaria: runbooks](#4-operación-diaria-runbooks)
5. [Validación local](#5-validación-local)
6. [Qué revisar de forma periódica](#6-qué-revisar-de-forma-periódica)
7. [Diagnóstico de fallos](#7-diagnóstico-de-fallos)
8. [Qué falta por implementar](#8-qué-falta-por-implementar)

---

## 1. Qué es y qué no es esto

**Es** el plano de control de lo que vive *dentro* de una organización de GitHub
Enterprise Cloud: equipos, repositorios, permisos efectivos y reglas de rama,
expresados como datos en `catalog/` y materializados por Terraform.

**No es**: no crea la organización ni el Enterprise (eso se compra y se crea una
vez, a mano), no gestiona el contenido de los repositorios de producto, no
despliega aplicaciones y no sustituye al IdP como origen de identidad.

La pieza central no es Terraform, es el catálogo:

```
catalog/*.yaml            los datos: qué equipos, qué repos, quién accede
      |  schemas/catalog.schema.json + scripts/validate_catalog.py  (validación)
      |  environments/pilot/locals.tf                               (composición y naming)
modules/{team,repository,team-repository-access,ruleset}            (el cómo)
      |
GitHub Enterprise Cloud
```

Terraform es el motor. **La interfaz es el pull request.**

### Lo que gestiona hoy

| Recurso GitHub | Módulo | Origen en el catálogo |
|---|---|---|
| `github_team` | `modules/team` | `catalog/teams.yaml` |
| `github_repository` + rama por defecto + `.github/CODEOWNERS` | `modules/repository` | `catalog/repositories.yaml` |
| `github_team_repository` | `modules/team-repository-access` | `catalog/access-bindings.yaml` |
| `github_repository_ruleset` | `modules/ruleset` | derivado de `criticality` |

### Lo que NO gestiona todavía

Ajustes de organización, rulesets a nivel de organización, políticas de Actions,
secretos de organización, entornos de los repos de producto, Dependabot,
propiedades personalizadas y el flujo de excepciones con vencimiento. Ver
[sección 8](#8-qué-falta-por-implementar).

---

## 2. Requisitos previos

### Herramientas

| Herramienta | Versión | Para qué |
|---|---|---|
| Terraform | `>= 1.6.0, < 2.0.0` (CI usa 1.13.0) | plan y apply |
| Python | 3.12 + `pyyaml` | validador de catálogo |
| Git | cualquiera reciente | el flujo es por PR |

```powershell
pip install pyyaml
terraform version
```

Define la caché de plugins para no duplicar el binario del provider (27 MB por
directorio) en cada módulo:

```powershell
# PowerShell, persistente
[Environment]::SetEnvironmentVariable('TF_PLUGIN_CACHE_DIR', "$env:APPDATA\terraform.d\plugin-cache", 'User')
New-Item -ItemType Directory -Force "$env:APPDATA\terraform.d\plugin-cache" | Out-Null
```

### Accesos que necesitas como administrador

- **Owner** de la organización de GitHub (para crear la App, los entornos y
  cambiar los ajustes de la organización).
- Permiso para crear rol IAM, bucket S3 y tabla DynamoDB en la cuenta AWS que
  aloja el state.
- Acceso de administración al IdP, si vas a gobernar la pertenencia a equipos
  por SCIM.

---

## 3. Configuración inicial en GitHub

**Hazlo en este orden.** Cada paso depende del anterior. Los códigos `SPE-NN`
son las historias de Jira que cubren el trabajo.

### 3.0 Decisiones que bloquean todo lo demás

No empieces a configurar hasta cerrar estas tres. Cambiarlas después implica
renombrar repositorios, que en GitHub rompe remotes, webhooks y enlaces.

| Decisión | Dónde se materializa | Historia |
|---|---|---|
| Organización piloto definitiva | `vars.PILOT_GITHUB_ORG` | SPE-12 |
| Código ORG (`srj` es **propuesta**, no aprobado) | `org_prefix`, ver ADR-0001 | SPE-20 |
| EMU vs cuentas personales | modelo de identidad completo | SPE-15 |

Con `org_prefix = "srj"`, `ecommerce-web` se materializa como
`srj-ecommerce-web`. Si el Architecture Board aprueba otro código, cambia el
nombre físico de todos los repositorios.

### 3.1 Ajustes de la organización — el control más importante

Esto es lo que **nadie suele configurar** y sin lo cual el modelo entero es
opcional. Si un miembro puede crear un repositorio desde la UI, el catálogo deja
de ser el origen de la verdad el primer día.

En `https://github.com/organizations/<org>/settings/member_privileges`:

| Ajuste | Valor | Por qué |
|---|---|---|
| Base permissions | **No permission** | el acceso solo llega por binding de equipo; es la premisa de la prueba de mínimo privilegio (SPE-35) |
| Members can create repositories | **Desactivado** (public, private e internal) | fuerza el alta por catálogo |
| Members can delete or transfer repositories | **Desactivado** | la baja es un flujo controlado (SPE-39) |
| Members can change repository visibilities | **Desactivado** | la visibilidad la fija `data_classification` |
| Members can delete issues | Desactivado | trazabilidad |
| Allow forking of private repositories | **Desactivado** | evita fuga de código confidencial |
| Require two-factor authentication | **Activado** | base de seguridad |

En `.../settings/security`:

- **Personal access tokens**: exige aprobación para PAT de grano fino y
  **restringe el acceso de PAT clásicos** a la organización. Si no, un PAT
  personal puede hacer lo que la App hace con permisos mínimos.
- **SSO / SAML**: obligatorio una vez el IdP esté conectado (SPE-16).
- **Secret scanning** y **push protection**: a nivel de organización, para todos
  los repos. Requiere licencia Advanced Security — confírmala en SPE-13 antes de
  poner `advanced_security_enabled = true`.
- **Audit log streaming**: envíalo a tu SIEM. No lo gestiona Terraform.

En `.../settings/actions`:

- **Allowed actions**: *Allow select actions* y permite solo lo que usas
  (`actions/*`, `hashicorp/setup-terraform`, `aws-actions/configure-aws-credentials`,
  `bridgecrewio/checkov-action`, `terraform-linters/setup-tflint`).
- **Workflow permissions**: *Read repository contents permission* por defecto.
- **Require approval for all outside collaborators**.

En `.../settings/repository-defaults`: rama por defecto `main`.

> **Revisa esto antes de cada auditoría.** Son ajustes que hoy se tocan a mano y
> por tanto pueden derivar sin que nadie se entere. Llevarlos a código es el
> punto 8.1.

### 3.2 GitHub App de automatización (SPE-24)

No uses un PAT. Un PAT lleva la identidad de una persona, hereda todos sus
permisos y muere cuando esa persona se va.

Crea la App en `https://github.com/organizations/<org>/settings/apps/new`.

**Permisos de repositorio**

| Permiso | Nivel | Lo necesita |
|---|---|---|
| Administration | Read & write | `github_repository`, `github_repository_ruleset`, rama por defecto |
| Contents | Read & write | `github_repository_file` (el `CODEOWNERS`) |
| Metadata | Read (obligatorio) | — |

**Permisos de organización**

| Permiso | Nivel | Lo necesita |
|---|---|---|
| Members | Read & write | `github_team`, `github_team_members`, `github_team_repository` |
| Administration | Read & write | solo si adoptas ajustes o rulesets de organización (punto 8.1) |

**Instalación**: instálala en la organización con **All repositories**, no con
*Only select repositories*. La App crea repositorios nuevos; una lista fija no
los incluiría y el `apply` fallaría con 403 justo después de crearlos.

Guarda: **App ID**, **Installation ID** (sale en la URL de la instalación) y la
**clave privada `.pem`**, que se descarga una sola vez.

No la des de alta como `maintainer` de ningún equipo: el módulo `team` ya pone
`create_default_maintainer = false` precisamente para eso.

### 3.3 Backend remoto del state (SPE-23)

[backend.tf](../environments/pilot/backend.tf) está **vacío a propósito**:

```hcl
terraform {
  backend "s3" {}
}
```

La configuración se inyecta por `-backend-config` desde CI, así que los nombres
de bucket y de cuenta nunca se versionan.

Provisiona en AWS:

- **Bucket S3**: versionado **activado** (es tu única recuperación ante un state
  corrupto), cifrado SSE-KMS o AES256, *block public access* total, y política
  que deniegue `s3:PutObject` sin cifrado.
- **Tabla DynamoDB**: clave de partición `LockID` (String). Sin esto, dos applies
  simultáneos corrompen el state.
- **Rol IAM con OIDC**, sin claves de acceso estáticas. Confianza con
  `token.actions.githubusercontent.com`, audiencia `sts.amazonaws.com`, y
  condición sobre `sub`:

```
repo:<org>/platform-engineering:environment:pilot-plan
repo:<org>/platform-engineering:environment:pilot-apply
```

**Usa dos roles, no uno.** Los secretos son por entorno, así que puedes dar a
`pilot-plan` un rol más débil que a `pilot-apply` usando el mismo nombre de
secreto:

| Rol | Permisos |
|---|---|
| plan | `s3:GetObject`, `s3:ListBucket`, `kms:Decrypt`, y lock en DynamoDB (`GetItem`, `PutItem`, `DeleteItem`) |
| apply | lo anterior **más** `s3:PutObject` y `kms:Encrypt`/`GenerateDataKey` |

`terraform plan` toma el lock aunque no escriba state: por eso el rol de plan
también necesita escribir en DynamoDB.

### 3.4 Secretos y variables del repositorio de plataforma

Los workflows esperan **exactamente** estos nombres. Defínelos a nivel de
**entorno**, no de repositorio, para que `pilot-plan` y `pilot-apply` puedan
tener valores distintos.

**Secrets**

| Nombre | Contenido |
|---|---|
| `TF_STATE_ROLE_ARN` | ARN del rol IAM (distinto en plan y en apply) |
| `TF_STATE_BUCKET` | nombre del bucket S3 |
| `TF_LOCK_TABLE` | nombre de la tabla DynamoDB |
| `TF_GITHUB_APP_ID` | App ID |
| `TF_GITHUB_APP_INSTALLATION_ID` | Installation ID |
| `TF_GITHUB_APP_PEM` | contenido completo del `.pem`, saltos de línea incluidos |

**Variables**

| Nombre | Valor |
|---|---|
| `AWS_REGION` | región del bucket y la tabla |
| `PILOT_GITHUB_ORG` | login de la organización piloto |
| `ALLOW_DESTROY` | **no la definas**, o ponla a `false` |

`ALLOW_DESTROY` es el guardrail de destrucción: el apply cuenta las acciones
`delete` del plan y aborta si hay alguna y la variable no vale exactamente
`"true"`. Ponla a `true` solo durante la ventana de un borrado aprobado, y
quítala al terminar.

### 3.5 Entornos protegidos (SPE-32) — aquí vive la aprobación

**Esto es lo más fácil de pasar por alto y lo más caro si falta.** El workflow de
apply **no crea** el control de aprobación: solo declara `environment: pilot-apply`.
Si ese entorno no existe con revisores obligatorios, GitHub lo crea al vuelo sin
protección y **el apply se ejecuta sin que nadie lo apruebe**.

En `.../settings/environments`, crea dos:

**`pilot-plan`**

- Required reviewers: **ninguno** (debe correr solo en cada PR).
- Deployment branches: **All branches**. Si lo restringes a `main`, el job de
  plan de los PR queda bloqueado para siempre, porque el ref de un
  `pull_request` es `refs/pull/N/merge`.
- Secretos: los seis de arriba, con el rol de **plan**.

**`pilot-apply`**

- Required reviewers: **al menos uno**, y que sea alguien del equipo de
  plataforma distinto de quien abre los PR de catálogo.
- **Prevent self-review: activado.** Esto es lo que implementa de verdad la
  separación de funciones de la matriz RACI (SPE-14). Sin esta casilla, quien
  mergea se aprueba a sí mismo.
- Deployment branches: **Protected branches only** (o `main`).
- Wait timer: 0 está bien; el revisor ya es la barrera.
- Secretos: los seis, con el rol de **apply**.

### 3.6 Protección del propio repositorio de plataforma

Este repositorio es la llave de la organización entera. Protégelo al menos igual
que a los que gobierna. Un ruleset sobre `main`:

- PR obligatorio, mínimo **2 aprobaciones**.
- `require_code_owner_review`: [CODEOWNERS](../CODEOWNERS) ya reserva
  `/catalog/`, `/schemas/`, `/modules/ruleset/`, `/.github/workflows/` y
  `/environments/` a Platform Engineering.
- Checks obligatorios: `catalog`, `terraform`, `lint`, `security`, `plan`.
- Bloquea borrado y force push; exige historial lineal.

> **Pendiente real**: `CODEOWNERS` apunta a `@solutionserj-tech/platform-engineering`.
> Si la organización piloto se llama de otra forma (SPE-12), ese equipo no existe
> y GitHub ignora el archivo en silencio, *sin error*. Verifica en la pestaña de
> CODEOWNERS del repositorio que no hay avisos de equipo desconocido.

### 3.7 Si la organización ya tiene repositorios

Terraform fallará con `name already exists`. **No borres nada.** Adopta los
recursos con bloques `import` (Terraform >= 1.5), que son revisables en PR a
diferencia de `terraform import`:

```hcl
import {
  to = module.repository["srj.ecommerce.ecommerce-web"].github_repository.this
  id = "srj-ecommerce-web"
}
```

Haz el `plan` y revisa que **no** haya cambios destructivos: si el repositorio
real difiere del baseline, el plan intentará alinearlo. Decide qué baseline gana
antes del apply, no después.

### 3.8 Checklist antes del primer apply

```
[ ] org_prefix aprobado por el Architecture Board        (SPE-20, ADR-0001)
[ ] organización piloto confirmada                        (SPE-12)
[ ] modelo EMU vs cuentas personales decidido             (SPE-15)
[ ] licencia Advanced Security verificada                 (SPE-13)
[ ] ajustes de organización del punto 3.1 aplicados
[ ] GitHub App creada, instalada en "All repositories"    (SPE-24)
[ ] bucket S3 + DynamoDB + 2 roles OIDC                   (SPE-23)
[ ] 6 secretos + 2 variables en cada entorno
[ ] pilot-plan creado, todas las ramas, sin revisores     (SPE-32)
[ ] pilot-apply creado, revisores + prevent self-review   (SPE-32)
[ ] ruleset sobre main del repositorio de plataforma
[ ] los equipos de CODEOWNERS existen en la organización
[ ] bypass_actors resuelto (ver 7.3)  <-- bloquea el 2.º apply
[ ] actions fijadas a SHA                                 (SPE-33)
```

---

## 4. Operación diaria: runbooks

Todos siguen el mismo flujo, y es el único camino:

```
rama -> editas catalog/*.yaml -> PR -> CI valida y publica el plan
     -> revisión humana del plan -> merge a main -> aprobación de pilot-apply
     -> apply -> verificación
```

### 4.1 Alta de repositorio [no ejecutado — SPE-37]

**No se toca código Terraform.** Son dos ficheros.

En [catalog/repositories.yaml](../catalog/repositories.yaml):

```yaml
  - name: ecommerce-payments          # minúsculas y guiones; es el ID lógico
    product_id: ecommerce             # debe existir en products.yaml
    component_id: api                 # debe ser un componente de ese producto
    owner_team: ecommerce-dev         # debe existir en teams.yaml
    description: "Servicio de pagos del producto E-commerce."
    visibility: private
    criticality: tier-1               # tier-1 => 2 aprobaciones en el ruleset
    data_classification: confidential
    lifecycle: active
    topics: [payments]                # el stack añade producto, owner, env y criticidad
```

Obligatorios por esquema: `name`, `product_id`, `owner_team`, `description`,
`criticality`, `lifecycle`.

En [catalog/access-bindings.yaml](../catalog/access-bindings.yaml), uno por cada
equipo que deba acceder — **sin binding el repositorio nace inaccesible**, que es
el comportamiento correcto:

```yaml
  - team_id: ecommerce-dev
    repository: ecommerce-payments
    permission: push                  # pull | triage | push | maintain | admin
    justification: "Equipo propietario del componente de pagos."
```

Valida en local, abre el PR, y **lee el plan** en el resumen del workflow. Debe
mostrar exactamente: 1 `github_repository`, 1 `github_branch_default`, 1
`github_repository_file`, 1 `github_repository_ruleset` y N
`github_team_repository`. Si aparece algo más, para y entiéndelo.

Resultado: repositorio `srj-ecommerce-payments`, privado, sin merge commits,
borrado de rama al mergear, alertas de vulnerabilidad activas,
`archive_on_destroy = true`, `CODEOWNERS` apuntando a `@<org>/ecommerce-dev`, y
ruleset con 2 aprobaciones por ser tier-1.

### 4.2 Alta de equipo

En [catalog/teams.yaml](../catalog/teams.yaml):

```yaml
  - id: data-platform
    name: Data Platform
    slug: data-platform               # el slug es lo que ve GitHub; no lo cambies después
    department_id: ti                 # debe existir en departments.yaml
    description: "Plataforma de datos."
    privacy: closed
    maintainers: []                   # vacío si SCIM gobierna la pertenencia
    status: active                    # locals.tf solo materializa los 'active'
```

Si `manage_team_membership = false` (el valor por defecto y el recomendado con
IdP), Terraform crea el equipo pero **no** toca sus miembros: eso lo hace SCIM.
Ponerlo a `true` con SCIM activo provoca una pelea permanente entre los dos.

Los equipos anidados (`parent_team_id`) están diferidos a **SPE-43**: hoy
`main.tf` pasa `parent_team_id = null` porque la auto-referencia dentro del mismo
`for_each` crearía un ciclo.

### 4.3 Cambio de permisos

Edita la línea del binding en `access-bindings.yaml`. En el plan debe verse un
`~ update in-place` sobre `github_team_repository`, nunca un `destroy/create`:
eso significaría que cambiaste `team_id` o `repository`, no el permiso.

Para **quitar** un acceso, borra el binding. El plan mostrará un `delete` y el
guardrail **abortará el apply**. Es intencionado: un borrado de acceso pasa por
la ventana aprobada de `ALLOW_DESTROY`.

### 4.4 Baja: deprecar y retirar [no ejecutado — SPE-39]

Dos estados, con efectos distintos:

| `lifecycle` | Efecto |
|---|---|
| `deprecated` | **sigue gestionado**; `locals.tf` lo conserva a propósito, para archivarlo de forma controlada |
| `retired` | `locals.tf` lo **excluye**; Terraform deja de gestionarlo |

Pasar a `retired` genera un `delete` en el plan. Que no te asuste: el módulo
`repository` tiene `archive_on_destroy = true`, así que GitHub **archiva** el
repositorio en lugar de borrarlo. Aun así el guardrail abortará el apply hasta
que pongas `ALLOW_DESTROY=true` de forma deliberada.

Secuencia recomendada: `active` -> `deprecated` (avisa a los equipos, quita los
bindings de escritura) -> esperar el periodo de gracia -> `retired`.

### 4.5 Excepción de nomenclatura

Solo con aprobación registrada. Añade `name_override` a la entrada:

```yaml
    name_override: legacy-billing-core   # excepción aprobada: ADR-00XX
```

El adaptador lo respeta tal cual y se salta el prefijo. Escribe el ADR en
`docs/decisions/` en el mismo PR, o la excepción queda sin rastro.

### 4.6 Excepción de acceso individual

El flujo con vencimiento es **SPE-36 y no está implementado**. Hoy el catálogo
solo expresa acceso por equipo. Hasta que exista, trata cualquier grant
individual como incidente: concédelo en la UI, documéntalo, y ábrele un ticket de
retirada con fecha. Ver punto 8.1 para la forma correcta.

### 4.7 Subir la versión del provider

`versions.tf` fija `~> 6.6`. Antes de subir de minor, lee el changelog (el
provider de GitHub cambia comportamiento en minors) y actualiza el lock en los
cinco sitios:

```powershell
foreach ($d in @('environments/pilot','modules/team','modules/repository','modules/team-repository-access','modules/ruleset')) {
  terraform -chdir=$d init -backend=false -upgrade
}
```

El lock file **sí se versiona** (`.gitignore` lo fuerza con
`!.terraform.lock.hcl`, exigido por SPE-22). Commitea los cinco
`.terraform.lock.hcl` en el PR.

---

## 5. Validación local

Nada de esto toca GitHub ni necesita credenciales.

```powershell
# 1. Catálogo: esquema, naming, duplicados, integridad referencial
python scripts/validate_catalog.py --catalog catalog

# 2. Pruebas del propio validador
python tests/test_catalog_validator.py

# 3. Formato
terraform fmt -check -recursive

# 4. El stack, sin backend
terraform -chdir=environments/pilot init -backend=false
terraform -chdir=environments/pilot validate

# 5. Pruebas de los módulos
foreach ($m in @('team','repository','team-repository-access','ruleset')) {
  terraform -chdir="modules/$m" init -backend=false
  terraform -chdir="modules/$m" test
}
```

Si el paso 1 falla, el PR no pasará: el job `catalog` es prerrequisito de todos
los demás.

---

## 6. Qué revisar de forma periódica

### Semanal

- **Drift**: `terraform plan` sobre `main` sin cambios en el catálogo debe dar
  "no changes". Cualquier otra cosa es un cambio hecho a mano en GitHub. Hoy
  esto se comprueba a mano; automatizarlo es el punto 8.2 (SPE-38, SPE-41).
- **Ejecuciones del workflow de apply**: toda ejecución debe tener una aprobación
  registrada. Una sin aprobación significa que `pilot-apply` perdió su
  protección.
- **`ALLOW_DESTROY`**: debe estar ausente o en `false`.

### Mensual

- **Ajustes de organización del punto 3.1**: se tocan a mano, así que derivan.
  Repasa la lista entera, especialmente *members can create repositories*.
- **Permisos efectivos**: `terraform output access_bindings` frente a
  `catalog/access-bindings.yaml`. Deben ser idénticos.
- **Colaboradores individuales**: cualquier usuario con acceso directo a un
  repositorio es, por definición, una excepción no declarada. Lístalos y
  retíralos o conviértelos en binding de equipo.
- **Equipos de CODEOWNERS**: que todos existan (GitHub falla en silencio).
- **Admins de la organización**: la lista debe ser corta y conocida.
- **Instalación de la App**: sigue en *All repositories* y con los permisos
  mínimos; GitHub pide reaceptar cuando se amplían.

### Trimestral

- **Rotación de la clave privada de la App**: genera una nueva, actualiza
  `TF_GITHUB_APP_PEM` en los dos entornos, y revoca la anterior.
- **Offboarding end-to-end** (SPE-17): da de baja a un usuario de prueba en el
  IdP y comprueba que pierde el acceso en GitHub.
- **Prueba de mínimo privilegio** (SPE-35): un usuario sin binding no debe poder
  leer ni escribir. Déjalo documentado con evidencia.
- **Versiones del provider y de Terraform**, y las actions fijadas a SHA.
- **Versionado del bucket de state**: comprueba que puedes restaurar una versión
  anterior. Un backend que no sabes restaurar no es un backup.

---

## 7. Diagnóstico de fallos

### 7.1 `403` o `Resource not accessible by integration`

Falta un permiso de la App, o la App está instalada en *Only select
repositories* y el recurso es nuevo. Revisa el punto 3.2. Tras ampliar permisos,
un Owner debe **aceptar la solicitud** en los ajustes de la instalación; hasta
entonces el permiso nuevo no aplica.

### 7.2 `Not authorized to perform sts:AssumeRoleWithWebIdentity`

La condición `sub` del rol IAM no coincide. Con `environment:` en el workflow, el
claim es `repo:<org>/<repo>:environment:<nombre>`, **no** `ref:refs/heads/main`.
Los dos entornos necesitan su entrada.

### 7.3 `changes must be made through a pull request` al escribir CODEOWNERS

**Esto te va a pasar en el segundo apply y conviene arreglarlo antes del
primero.**

El módulo `repository` escribe `.github/CODEOWNERS` con un push directo a la rama
por defecto (`github_repository_file`). El módulo `ruleset` protege esa misma
rama exigiendo PR. En el primer apply funciona porque el fichero se crea antes de
que exista el ruleset; en cuanto cambie el `owner_team` de un repositorio, el
push se rechaza.

La solución es que la App sea `bypass_actor` del ruleset, pero
[modules/ruleset/main.tf](../modules/ruleset/main.tf) fija
`actor_type = "Team"` en el bloque `bypass_actors`, así que hoy **no se puede
declarar una App** como actor de bypass. Hay que hacer `actor_type` configurable
antes de depender de esto; además `main.tf` pasa `bypass_actor_ids = []`.

Alternativa de emergencia: pon `codeowners_content = ""` para que Terraform deje
de gestionar el fichero, y gestiónalo por PR como cualquier otro contenido.

### 7.4 `Error acquiring the state lock`

Un apply anterior murió sin liberar el lock. Confirma que **no hay ninguna
ejecución en curso** y libera con el ID que indica el error:

```powershell
terraform -chdir=environments/pilot force-unlock <LOCK_ID>
```

Nunca lo hagas a ciegas: si había un apply vivo, corrompes el state.

### 7.5 `name already exists`

El recurso existe en GitHub y no en el state. Adóptalo con `import` (punto 3.7).
No lo borres en GitHub para que Terraform lo recree: perderías el historial.

### 7.6 El ruleset no aplica

Si el repositorio tiene *branch protection* clásica además del ruleset, se
solapan y gana la regla más restrictiva de forma poco intuitiva. Elimina la
protección clásica y deja solo rulesets.

### 7.7 El plan está vacío pero esperabas cambios

Causas habituales, en orden de frecuencia: el equipo tiene `status` distinto de
`active`; el repositorio está en `retired`; editaste el catálogo pero no el
binding; o estás mirando el plan de otro PR.

### 7.8 Recuperación: el state se perdió o se corrompió

1. No ejecutes `apply`. Un apply con state vacío intentaría recrear todo.
2. Restaura la versión anterior del objeto en S3 (por eso el versionado es
   obligatorio).
3. Si no hay versión recuperable, reconstruye con bloques `import`, un recurso a
   la vez, validando con `plan` que no hay destrucciones.

---

## 8. Qué falta por implementar

Lo que hay hoy gobierna equipos, repositorios, accesos y reglas de rama. Para ser
el plano de control completo de la administración de GitHub, por orden de valor:

### 8.1 Completar el plano de control (lo que más falta)

Todo esto son ajustes que **hoy se tocan a mano** y por tanto derivan sin dejar
rastro. Llevarlos a código los hace revisables y auditables:

| Qué | Recurso del provider | Reemplaza a |
|---|---|---|
| Ajustes de organización | `github_organization_settings` | todo el punto 3.1 |
| Rulesets de organización | `github_organization_ruleset` | un ruleset por repo; aplica a los futuros automáticamente |
| Política de Actions | `github_actions_organization_permissions` | la lista de actions permitidas, a mano |
| Secretos y variables de organización | `github_actions_organization_secret`, `_variable` | secretos repetidos repo a repo |
| Rol de Security Manager | `github_organization_security_manager` | asignación manual |
| Dependabot | `github_repository_dependabot_security_updates` | activación manual |
| Webhooks de organización | `github_organization_webhook` | integraciones sin control |
| Entornos de los repos de producto | `github_repository_environment` + reglas de protección | cada equipo los configura a su manera |

Dos más, con matices:

- **Excepciones con vencimiento (SPE-36)**: `github_repository_collaborator`
  alimentado por un `catalog/exceptions.yaml` con `expiry` obligatorio, y un
  workflow programado que falle cuando una excepción caduque. Así el vencimiento
  es un hecho verificable, no una promesa.
- **Propiedades personalizadas**: GitHub tiene *custom properties* a nivel de
  organización, que son un hogar mejor que los topics para `cost-center`,
  `data-classification` y `domain` — [naming.md](naming.md) explica por qué esos
  metadatos se quedaron fuera de los topics (límite de 20 y caracteres
  restringidos). Verifica el nombre exacto del recurso en la documentación del
  provider 6.x antes de implementarlo; la cobertura de custom properties cambió
  entre versiones.

El bloqueante práctico: casi todo lo anterior necesita **Organization:
Administration (write)** en la App, un permiso bastante más potente que los
actuales. Decide y documenta ese salto en un ADR.

### 8.2 Operación

| Qué | Por qué | Historia |
|---|---|---|
| **Detección de drift programada** | hoy el drift solo se ve si alguien mira. Un workflow con cron y `terraform plan -detailed-exitcode` (código 2 = hay cambios) que abra un issue al detectarlo | SPE-38, SPE-41 |
| **Reporte de permisos efectivos** | convertir `terraform output access_bindings` en un artefacto versionado por ejecución: la evidencia de auditoría que hoy hay que fabricar a mano | SPE-41 |
| **Política como código sobre el plan** | el workflow de PR hace `grep` sobre el texto del plan para detectar escalada de privilegios. Conftest/OPA sobre `plan.json` expresa reglas reales: "ningún repo tier-1 puede ser público", "ningún binding puede ser `admin`" | — |
| **Actions fijadas a SHA** | hoy van por tag, que es mutable: quien controle el tag ejecuta código en un workflow con credenciales de la organización | SPE-33 |
| **Repositorios plantilla** | `template` en `github_repository` para que los repos nuevos nazcan con CI, licencia y estructura | SPE-43 |
| **Promoción a producción** | solo existe `environments/pilot`. Falta `environments/prod` con su propio state, entornos y revisores | SPE-43 |
| **Baseline aplicado y verificado** | el punto 3.1 como lista de chequeo ejecutable, no como tabla en un manual | SPE-34 |

### 8.3 Lo que no deberías construir todavía

Un **portal de autoservicio** está deliberadamente fuera de alcance: la épica de
CI/CD (SPE-6) lleva `out_of_scope: "Portal de autoservicio"`. El motivo es que el
pull request ya *es* la interfaz, y aporta gratis lo que un portal tendría que
reconstruir: identidad del IdP, autorización por CODEOWNERS, revisión del `plan`
exacto, aprobación separada de la ejecución, auditoría en el historial de git y
rollback con `git revert`.

Un portal se justifica cuando quien pide repositorios no maneja YAML ni git, o
cuando el volumen convierte los PR en cuello de botella. Y entonces la forma
correcta es un portal que **escriba el YAML y abra el PR**, nunca uno que llame a
la API de GitHub por su cuenta: el catálogo sigue siendo el único origen de la
verdad y Terraform el único que escribe.

Tienes los insumos para decidirlo con datos: **SPE-42** instrumenta los KPI con
línea base real y **SPE-37** mide el alta end-to-end. Si con plantillas (SPE-43)
el alta cuesta poco, el portal no se justifica.

---

## Referencias

| Documento | Contenido |
|---|---|
| [README.md](../README.md) | estado del andamiaje y bloqueantes antes de aplicar |
| [docs/naming.md](naming.md) | adaptador de nomenclatura, ID lógico frente a nombre físico |
| [ADR-0001](decisions/ADR-0001-codigo-org-y-nombres-de-repositorio.md) | código ORG y nombres de repositorio |
| [ADR-0002](decisions/ADR-0002-sin-modulo-repository-baseline.md) | por qué no hay módulo `repository-baseline` |
| [ADR-0003](decisions/ADR-0003-pertenencia-a-equipos-y-atributo-deprecado.md) | pertenencia a equipos y atributo deprecado |
| [docs/backlog/backlog.yaml](backlog/backlog.yaml) | backlog con las claves SPE-1 a SPE-43 |
| `modules/*/README.md` | contrato de cada módulo: inputs, outputs y ejemplo |
