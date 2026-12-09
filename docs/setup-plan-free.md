# Puesta en marcha del MVP en plan GitHub Free

Pasos exactos para dejar funcionando el flujo
**PR → plan → aprobación → apply** sobre la organización `solutionserj-tech`
con plan **Free** y backend de state en AWS.

Complementa la sección 3 de [manual-operacion.md](manual-operacion.md), que
asume GitHub Enterprise Cloud. Aquí se indica qué cambia en Free y en qué orden
hacerlo. Tiempo estimado: 1–2 horas.

## Qué limita el plan Free

| Funcionalidad | Repo público | Repo privado |
|---|---|---|
| Entornos con *required reviewers* | Sí | **No** |
| Rulesets / protección de rama | Sí | **No** (403) |
| Secret scanning y push protection | Sí | No |
| Equipos y permisos por equipo | Sí | Sí |

Consecuencias para este MVP:

- **El repo `platform-engineering` debe seguir siendo público.** Es lo que
  permite que el apply exija aprobación. No contiene secretos: las credenciales
  van en *GitHub Secrets*. Revisa igualmente que no haya nada que no quieras
  exponer (por ejemplo, la URL de Jira en `docs/backlog/README.md`).
- **Los repos del catálogo (`srj-ecommerce-*`) son privados**, así que
  **no tendrán rulesets**. Se gestiona con `RULESETS_ENABLED=false`. Equipos,
  permisos, topics, CODEOWNERS y baseline de configuración sí se aplican.
  Para tener protección de rama hay dos salidas: pasar a GitHub Team, o
  declarar los repos como `public` en el catálogo.

## Paso 0 — Herramientas locales

Ya instaladas en esta máquina: Terraform 1.13.0, AWS CLI v2 y Python.

```powershell
aws sts get-caller-identity     # debe devolver tu cuenta
pip install pyyaml              # para el validador del catálogo
```

## Paso 1 — Ajustes de la organización (10 min)

### 1.1 Privilegios de miembros

En https://github.com/organizations/solutionserj-tech/settings/member_privileges:

| Ajuste | Valor |
|---|---|
| Base permissions | **No permission** |
| Repository creation → Public / Private | **Desmarcar ambos** |
| Repository forking → Allow forking of private repositories | **Desmarcado** |
| Repository visibility change | **Desmarcado** (solo owners) |
| Repository deletion and transfer | **Desmarcado** |

Tú, como **Owner**, sigues pudiendo hacerlo todo. Estos límites son para los
miembros.

### 1.2 Autenticación

En https://github.com/organizations/solutionserj-tech/settings/security:

- **Require two-factor authentication**: activar. Antes, asegúrate de tener 2FA
  en tu propia cuenta.

### 1.3 Políticas de Actions

En https://github.com/organizations/solutionserj-tech/settings/actions:

- **Policies**: *Allow solutionserj-tech, and select non-solutionserj-tech,
  actions and reusable workflows*.
  - Marca *Allow actions created by GitHub*.
  - En la lista añade:
    ```
    hashicorp/setup-terraform@*,
    aws-actions/configure-aws-credentials@*,
    bridgecrewio/checkov-action@*,
    terraform-linters/setup-tflint@*
    ```
- **Workflow permissions**: *Read repository contents and packages permissions*.

### 1.4 Rama por defecto

En https://github.com/organizations/solutionserj-tech/settings/repository-defaults,
pon `main`.

## Paso 2 — Backend del state en AWS (10 min)

Desde la raíz del repo, en PowerShell, con tu sesión de AWS activa:

```powershell
.\scripts\bootstrap-aws-state.ps1 -Region us-east-1
```

El script crea:

- El bucket `srj-platform-tfstate-<cuenta>`: versionado, cifrado AES256, sin
  acceso público y solo HTTPS.
- La tabla `srj-platform-tflock` de locks.
- El proveedor OIDC de GitHub Actions.
- Dos roles IAM sin claves estáticas:
  - `srj-platform-tf-plan`: solo lectura del state, solo asumible desde el
    entorno `pilot-plan`.
  - `srj-platform-tf-apply`: lectura y escritura, solo asumible desde
    `pilot-apply`.

**Copia la salida final.** Son los valores del paso 4.

> Si PowerShell bloquea el script, ejecútalo así:
> `powershell -ExecutionPolicy Bypass -File .\scripts\bootstrap-aws-state.ps1`

## Paso 3 — GitHub App de automatización (10 min)

### 3.1 Crear la App

1. Abre https://github.com/organizations/solutionserj-tech/settings/apps/new.
2. Rellena:
   - **GitHub App name**: `srj-platform-terraform`. El nombre debe ser único en
     todo GitHub; si está cogido, añade un sufijo.
   - **Homepage URL**: `https://github.com/solutionserj-tech/platform-engineering`
   - **Webhook → Active**: **desmarcar**.
3. **Repository permissions**:
   - Administration: **Read and write**
   - Contents: **Read and write**
   - Metadata: Read-only (se marca solo)
4. **Organization permissions**:
   - Members: **Read and write**
5. **Where can this GitHub App be installed?** *Only on this account*.
6. Pulsa **Create GitHub App**.

### 3.2 Guardar las credenciales

1. Apunta el **App ID** que aparece arriba en la página de la App.
2. Baja hasta **Private keys → Generate a private key**. Se descarga un `.pem`
   **una sola vez**: guárdalo en un gestor de contraseñas y no en el repo.

### 3.3 Instalar la App

1. En el menú izquierdo pulsa **Install App → Install** junto a `solutionserj-tech`.
2. Elige **All repositories**, no *Only select*: la App crea repos nuevos.
3. Al terminar, la URL tiene la forma
   `.../settings/installations/12345678`. Ese número es el **Installation ID**.

## Paso 4 — Secretos, variables y entornos del repo (15 min)

Todo se hace en https://github.com/solutionserj-tech/platform-engineering/settings.

### 4.1 Variables del repositorio

Ruta: *Secrets and variables → Actions → pestaña Variables → New repository variable*.

| Nombre | Valor |
|---|---|
| `AWS_REGION` | `us-east-1`, o la región que usaste |
| `PILOT_GITHUB_ORG` | `solutionserj-tech` |
| `RULESETS_ENABLED` | `false` (plan Free con repos privados) |

**No crees** `ALLOW_DESTROY`.

### 4.2 Secretos del repositorio

Son los que no cambian entre plan y apply. Ruta: *Secrets and variables →
Actions → pestaña Secrets → New repository secret*.

| Nombre | Valor |
|---|---|
| `TF_STATE_BUCKET` | `srj-platform-tfstate-<cuenta>` (salida del paso 2) |
| `TF_LOCK_TABLE` | `srj-platform-tflock` |
| `TF_GITHUB_APP_ID` | App ID del paso 3.2 |
| `TF_GITHUB_APP_INSTALLATION_ID` | Installation ID del paso 3.3 |

### 4.3 Entorno `pilot-plan`

Ruta: *Environments → New environment → `pilot-plan`*.

- **Required reviewers**: ninguno.
- **Deployment branches and tags**: *No restriction*. Si lo restringes, el plan
  de los PR se queda bloqueado.
- **Environment secrets**:
  - `TF_STATE_ROLE_ARN`: ARN de `srj-platform-tf-plan`.
  - `TF_GITHUB_APP_PEM`: abre el `.pem` con el Bloc de notas y pega **todo**,
    incluidas las líneas `-----BEGIN` y `-----END`.

### 4.4 Entorno `pilot-apply` — aquí vive la aprobación

Ruta: *Environments → New environment → `pilot-apply`*.

- **Required reviewers**: márcalo y añádete. Si hay más gente en plataforma,
  añádela también.
- **Prevent self-review**:
  - Si **eres la única persona**, **déjalo desmarcado**. Si no, nadie podría
    aprobar los applies que dispara tu propio merge.
  - En cuanto haya un segundo revisor, márcalo: es la separación de funciones.
- **Deployment branches and tags**: *Selected branches and tags* → añade `main`.
- **Environment secrets**:
  - `TF_STATE_ROLE_ARN`: ARN de `srj-platform-tf-apply`.
  - `TF_GITHUB_APP_PEM`: el mismo `.pem`.

## Paso 5 — Prueba local opcional, antes de CI (5 min)

Sirve para ver qué va a crear Terraform sin depender de los workflows. Usa el
**state real de S3**, así que no hagas apply desde local.

```powershell
# Credenciales temporales: una sesión de AWS con acceso al bucket y la App
$env:TF_VAR_github_organization        = "solutionserj-tech"
$env:TF_VAR_github_app_id              = "<App ID>"
$env:TF_VAR_github_app_installation_id = "<Installation ID>"
$env:TF_VAR_github_app_pem             = Get-Content -Raw "C:\ruta\a\la-app.pem"
$env:TF_VAR_rulesets_enabled           = "false"

terraform -chdir=environments/pilot init `
  -backend-config="bucket=<bucket>" `
  -backend-config="key=platform-engineering/pilot/terraform.tfstate" `
  -backend-config="region=us-east-1" `
  -backend-config="encrypt=true" `
  -backend-config="dynamodb_table=srj-platform-tflock"

terraform -chdir=environments/pilot plan
```

Resultado esperado:
- 3 equipos (`platform-engineering`, `ecommerce-dev`, `qa-automation`).
- 3 repos privados (`srj-ecommerce-web`, `srj-ecommerce-api`,
  `srj-ecommerce-mobile`) con su rama por defecto y su CODEOWNERS.
- 8 permisos de equipo.
- 0 rulesets.

Al terminar, borra las variables:
`Remove-Item Env:TF_VAR_github_app_pem, Env:TF_VAR_github_app_id, Env:TF_VAR_github_app_installation_id`.

> Si el equipo `platform-engineering` ya lo creaste a mano, el apply fallará con
> `name already exists`. Bórralo desde la UI (aún no tiene uso) o impórtalo
> según la sección 3.7 del manual.

## Paso 6 — Primer ciclo real

1. **PR a `develop`**. El workflow de PR corre con PR hacia `develop` o
   `main` y lanza catálogo, `terraform`, `tflint`, Checkov y plan. Revisa el plan
   en el *Summary* del run.
2. **PR de `develop` a `main`**. Tras el merge arranca
   `cd-platform-engineering-pilot-apply` y **se queda esperando** tu
   aprobación en el entorno `pilot-apply`.
3. **Aprobación**. En la pestaña *Actions*, abre el run y pulsa
   **Review deployments → pilot-apply → Approve and deploy**.
4. **Verificación**. Comprueba en
   https://github.com/orgs/solutionserj-tech/teams y en la lista de repos que
   existen los equipos y los tres repos `srj-ecommerce-*`.

Si el job de Checkov falla, el plan no se ejecuta, porque depende de él. Lee el
hallazgo en el log: o se corrige, o se suprime con un comentario
`#checkov:skip=<ID>:<motivo>` en el recurso.

## Paso 7 — Después del primer apply

1. **Asigna personas a los equipos.** Terraform crea los equipos vacíos
   (`manage_team_membership = false`). En
   https://github.com/orgs/solutionserj-tech/teams, entra en cada uno y usa
   *Add a member*. Como mínimo, añádete a `platform-engineering`.
2. **Comprueba el CODEOWNERS** del repo de plataforma: la pestaña *Code →
   CODEOWNERS* no debe mostrar avisos. El equipo `platform-engineering` ya
   existe.
3. **Protege `main` del repo de plataforma.** Ruta: *Settings → Rules →
   Rulesets → New branch ruleset*.
   - Name: `main-protection`. Enforcement: **Active**.
   - Target branches: **Include default branch**.
   - Marca *Restrict deletions* y *Block force pushes*.
   - Marca *Require a pull request before merging*. Approvals: `0` si trabajas
     solo y `1` en cuanto haya otra persona. Activa *Require review from Code
     Owners* solo cuando el equipo tenga más de un miembro.
   - Marca *Require status checks to pass* y añade los checks por su nombre
     visible: `Validar catalogo declarativo`, `Validaciones estaticas de
     Terraform`, `tflint`, `Escaneo de seguridad`, `Terraform plan`.
   - Opcional: añade un segundo ruleset igual para `develop`.

## Checklist

```
[ ] 1. Ajustes de organización (privilegios, 2FA, Actions)
[ ] 2. scripts/bootstrap-aws-state.ps1 ejecutado, salida guardada
[ ] 3. GitHub App creada, .pem guardado, instalada en All repositories
[ ] 4. 3 variables + 4 secretos de repo; pilot-plan y pilot-apply con 2 secretos cada uno
[ ] 5. (opcional) plan local revisado
[ ] 6. PR → plan OK → merge a main → apply aprobado
[ ] 7. Miembros en equipos, CODEOWNERS sin avisos, ruleset en main
```

## Pendientes que no bloquean el MVP

- `org_prefix = "srj"` sigue **sin aprobar** (ADR-0001). Si cambia después del
  primer apply, todos los repos se renombran.
- ST-052: fijar las actions de terceros a SHA.
- Los repos del catálogo no tienen protección de rama mientras sean privados en
  plan Free.
