<#
.SYNOPSIS
  Provisiona el backend remoto del state de Terraform (SPE-23) en AWS:
  bucket S3 versionado y cifrado, tabla DynamoDB de locks, proveedor OIDC de
  GitHub Actions y dos roles IAM (plan y apply) sin claves estaticas.

.DESCRIPTION
  Idempotente en lo razonable: si un recurso ya existe, avisa y continua.
  Requiere AWS CLI v2 autenticado con un usuario/rol con permisos de
  administrador de IAM, S3 y DynamoDB. Compatible con Windows PowerShell 5.1.

.EXAMPLE
  .\scripts\bootstrap-aws-state.ps1 -Region us-east-1
#>
param(
  [string]$Region = "us-east-1",
  [string]$Org    = "solutionserj-tech",
  [string]$Repo   = "platform-engineering",
  [string]$Prefix = "srj-platform"
)

$ErrorActionPreference = "Stop"

function Invoke-Aws {
  # Ejecuta aws y devuelve $true si tuvo exito; no aborta si el recurso existe.
  param([string[]]$Arguments, [string]$AllowError = "")
  # En PowerShell 5.1, redirigir stderr de un nativo con Stop lo vuelve
  # excepcion: aqui el error se evalua por $LASTEXITCODE.
  $ErrorActionPreference = "Continue"
  $out = & aws @Arguments 2>&1
  if ($LASTEXITCODE -ne 0) {
    $text = ($out | Out-String)
    if ($AllowError -and $text -match $AllowError) {
      Write-Host "  (ya existe, se continua)" -ForegroundColor Yellow
      return $false
    }
    throw "aws $($Arguments -join ' ') fallo:`n$text"
  }
  return $true
}

function Write-JsonFile {
  # PowerShell 5.1 rompe las comillas al pasar JSON a ejecutables nativos:
  # se usa file:// con ASCII (sin BOM).
  param([string]$Name, [string]$Content)
  $path = Join-Path $WorkDir $Name
  Set-Content -Path $path -Value $Content -Encoding Ascii
  return "file://$path"
}

$Account  = (aws sts get-caller-identity --query Account --output text).Trim()
if (-not $Account) { throw "No hay sesion de AWS CLI. Ejecuta 'aws configure' o 'aws sso login'." }

$Bucket   = "$Prefix-tfstate-$Account"
$Table    = "$Prefix-tflock"
$OidcArn  = "arn:aws:iam::${Account}:oidc-provider/token.actions.githubusercontent.com"
$StateKey = "platform-engineering/*"
$WorkDir  = Join-Path $env:TEMP "bootstrap-aws-state"
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null

Write-Host "Cuenta: $Account  Region: $Region  Bucket: $Bucket  Tabla: $Table" -ForegroundColor Cyan

# 1. Bucket S3 -------------------------------------------------------------
Write-Host "[1/6] Bucket S3"
$create = @("s3api", "create-bucket", "--bucket", $Bucket, "--region", $Region)
if ($Region -ne "us-east-1") {
  $create += @("--create-bucket-configuration", "LocationConstraint=$Region")
}
Invoke-Aws $create "BucketAlreadyOwnedByYou" | Out-Null

Invoke-Aws @("s3api", "put-bucket-versioning", "--bucket", $Bucket,
  "--versioning-configuration", "Status=Enabled") | Out-Null

$enc = Write-JsonFile "encryption.json" '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"},"BucketKeyEnabled":true}]}'
Invoke-Aws @("s3api", "put-bucket-encryption", "--bucket", $Bucket,
  "--server-side-encryption-configuration", $enc) | Out-Null

Invoke-Aws @("s3api", "put-public-access-block", "--bucket", $Bucket,
  "--public-access-block-configuration",
  "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true") | Out-Null

$bucketPolicy = Write-JsonFile "bucket-policy.json" @"
{"Version":"2012-10-17","Statement":[{"Sid":"DenyInsecureTransport","Effect":"Deny","Principal":"*","Action":"s3:*",
"Resource":["arn:aws:s3:::$Bucket","arn:aws:s3:::$Bucket/*"],"Condition":{"Bool":{"aws:SecureTransport":"false"}}}]}
"@
Invoke-Aws @("s3api", "put-bucket-policy", "--bucket", $Bucket, "--policy", $bucketPolicy) | Out-Null

# 2. DynamoDB --------------------------------------------------------------
Write-Host "[2/6] Tabla DynamoDB de locks"
Invoke-Aws @("dynamodb", "create-table", "--table-name", $Table, "--region", $Region,
  "--attribute-definitions", "AttributeName=LockID,AttributeType=S",
  "--key-schema", "AttributeName=LockID,KeyType=HASH",
  "--billing-mode", "PAY_PER_REQUEST") "ResourceInUseException" | Out-Null
$TableArn = "arn:aws:dynamodb:${Region}:${Account}:table/$Table"

# 3. Proveedor OIDC --------------------------------------------------------
Write-Host "[3/6] Proveedor OIDC de GitHub Actions"
Invoke-Aws @("iam", "create-open-id-connect-provider",
  "--url", "https://token.actions.githubusercontent.com",
  "--client-id-list", "sts.amazonaws.com",
  "--thumbprint-list", "6938fd4d98bab03faadb97b34396831e3780aea1") "EntityAlreadyExists" | Out-Null

# 4-5. Roles ---------------------------------------------------------------
function New-StateRole {
  param([string]$Name, [string]$Environment, [string[]]$S3ObjectActions)

  $trust = Write-JsonFile "trust-$Environment.json" @"
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Federated":"$OidcArn"},
"Action":"sts:AssumeRoleWithWebIdentity","Condition":{"StringEquals":{
"token.actions.githubusercontent.com:aud":"sts.amazonaws.com",
"token.actions.githubusercontent.com:sub":"repo:${Org}/${Repo}:environment:$Environment"}}}]}
"@
  $objActions = ($S3ObjectActions | ForEach-Object { "`"$_`"" }) -join ","
  $perms = Write-JsonFile "perms-$Environment.json" @"
{"Version":"2012-10-17","Statement":[
{"Sid":"ListBucket","Effect":"Allow","Action":"s3:ListBucket","Resource":"arn:aws:s3:::$Bucket"},
{"Sid":"StateObjects","Effect":"Allow","Action":[$objActions],"Resource":"arn:aws:s3:::$Bucket/$StateKey"},
{"Sid":"Locking","Effect":"Allow","Action":["dynamodb:DescribeTable","dynamodb:GetItem","dynamodb:PutItem","dynamodb:DeleteItem"],"Resource":"$TableArn"}]}
"@
  $created = Invoke-Aws @("iam", "create-role", "--role-name", $Name,
    "--assume-role-policy-document", $trust,
    "--description", "Terraform state $Environment - $Org/$Repo") "EntityAlreadyExists"
  if (-not $created) {
    Invoke-Aws @("iam", "update-assume-role-policy", "--role-name", $Name, "--policy-document", $trust) | Out-Null
  }
  Invoke-Aws @("iam", "put-role-policy", "--role-name", $Name,
    "--policy-name", "terraform-state", "--policy-document", $perms) | Out-Null
  return "arn:aws:iam::${Account}:role/$Name"
}

Write-Host "[4/6] Rol de plan (solo lectura del state + lock)"
$PlanRole = New-StateRole "$Prefix-tf-plan" "pilot-plan" @("s3:GetObject")

Write-Host "[5/6] Rol de apply (lectura y escritura del state + lock)"
$ApplyRole = New-StateRole "$Prefix-tf-apply" "pilot-apply" @("s3:GetObject", "s3:PutObject")

# 6. Resumen ---------------------------------------------------------------
Write-Host "[6/6] Listo. Valores para GitHub:" -ForegroundColor Green
Write-Host ""
Write-Host "  Variable AWS_REGION          = $Region"
Write-Host "  Secret   TF_STATE_BUCKET     = $Bucket"
Write-Host "  Secret   TF_LOCK_TABLE       = $Table"
Write-Host "  Secret   TF_STATE_ROLE_ARN   = $PlanRole   (entorno pilot-plan)"
Write-Host "  Secret   TF_STATE_ROLE_ARN   = $ApplyRole  (entorno pilot-apply)"
