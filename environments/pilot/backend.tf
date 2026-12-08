terraform {
  # Backend remoto cifrado, versionado y con locking (Plan seccion 7, D08).
  # La configuracion concreta se inyecta por CI con -backend-config para no
  # versionar nombres de bucket ni cuentas:
  #
  #   terraform init \
  #     -backend-config="bucket=${TF_STATE_BUCKET}" \
  #     -backend-config="key=platform-engineering/pilot/terraform.tfstate" \
  #     -backend-config="region=${AWS_REGION}" \
  #     -backend-config="encrypt=true" \
  #     -backend-config="dynamodb_table=${TF_LOCK_TABLE}"
  #
  # El state del piloto esta aislado de cualquier otro ambito (Plan seccion 7).
  backend "s3" {}
}
