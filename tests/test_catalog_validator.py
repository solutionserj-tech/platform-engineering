#!/usr/bin/env python3
"""Pruebas de mutacion del validador de catalogo (ST-021, ST-045).

Comprueba que cada defecto del catalogo es detectado. Un validador que solo
aprueba el caso bueno no demuestra nada.

Uso:  python tests/test_catalog_validator.py
"""
from __future__ import annotations

import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
SRC = REPO / "catalog"
VALIDATOR = REPO / "scripts" / "validate_catalog.py"

CASES = [
    ("campo obligatorio ausente", "repositories.yaml",
     lambda t: t.replace('    description: "Storefront web del producto E-commerce."\n', "", 1),
     "falta el campo obligatorio 'description'"),
    ("product_id inexistente", "repositories.yaml",
     lambda t: t.replace("product_id: ecommerce\n", "product_id: no-existe\n", 1),
     "no existe en products.yaml"),
    ("owner_team inexistente", "repositories.yaml",
     lambda t: t.replace("owner_team: ecommerce-dev", "owner_team: equipo-fantasma", 1),
     "no existe en teams.yaml"),
    ("component_id ajeno al producto", "repositories.yaml",
     lambda t: t.replace("component_id: web", "component_id: database", 1),
     "no existe en el producto"),
    ("nombre que incumple la nomenclatura", "repositories.yaml",
     lambda t: t.replace("- name: ecommerce-web", "- name: Ecommerce_Web", 1),
     "no cumple la sintaxis minusculas-ascii-con-guion"),
    ("criticidad fuera del catalogo controlado", "repositories.yaml",
     lambda t: t.replace("criticality: tier-1", "criticality: critico", 1),
     "no pertenece al catalogo controlado"),
    ("repositorio duplicado", "repositories.yaml",
     lambda t: t + "\n  - name: ecommerce-web\n    product_id: ecommerce\n    owner_team: ecommerce-dev\n    description: dup\n    criticality: tier-3\n    lifecycle: active\n",
     "duplicado"),
    ("permiso invalido en binding", "access-bindings.yaml",
     lambda t: t.replace("permission: push", "permission: write", 1),
     "no pertenece al catalogo controlado"),
    ("binding duplicado", "access-bindings.yaml",
     lambda t: t + "\n  - team_id: ecommerce-dev\n    repository: ecommerce-web\n    permission: admin\n    justification: dup\n",
     "binding duplicado"),
    ("binding sin justificacion", "access-bindings.yaml",
     lambda t: t.replace('    justification: "Equipo propietario del componente web."\n', "", 1),
     "falta el campo obligatorio 'justification'"),
    ("binding a repositorio inexistente", "access-bindings.yaml",
     lambda t: t.replace("repository: ecommerce-web", "repository: repo-fantasma", 1),
     "no existe en repositories.yaml"),
    ("correo electronico en el catalogo", "teams.yaml",
     lambda t: t.replace('description: "Opera la plataforma IaC, los modulos y los estandares."',
                         'description: "Contacto: ana.perez@empresa.com"', 1),
     "parece un correo electronico"),
    ("token filtrado en el catalogo", "teams.yaml",
     lambda t: t.replace('description: "Desarrollo del producto E-commerce."',
                         'description: "usa ghp_AbCdEfGhIjKlMnOpQrStUvWxYz012345"', 1),
     "parece un token de GitHub"),
    ("equipo huerfano de departamento", "teams.yaml",
     lambda t: t.replace("department_id: ti", "department_id: marketing", 1),
     "no existe en departments.yaml"),
    ("slug de equipo distinto del que deriva GitHub", "teams.yaml",
     lambda t: t.replace("name: QA Automation", "name: QA and Automation", 1),
     "no coincide con el que GitHub deriva del nombre"),
]


def run_case(filename, mutate, expected):
    with tempfile.TemporaryDirectory() as tmp:
        dst = Path(tmp) / "catalog"
        shutil.copytree(SRC, dst)
        target = dst / filename
        text = target.read_text(encoding="utf-8")
        mutated = mutate(text)
        if mutated == text:
            return False, "la mutacion no cambio el archivo (test invalido)"
        target.write_text(mutated, encoding="utf-8")
        proc = subprocess.run([sys.executable, str(VALIDATOR), "--catalog", str(dst)],
                              capture_output=True, text=True)
        out = proc.stdout + proc.stderr
        if proc.returncode == 0:
            return False, "el validador APROBO un catalogo defectuoso"
        if expected not in out:
            return False, f"mensaje inesperado; se esperaba '{expected}'"
        return True, ""


def main() -> int:
    print(f"Ejecutando {len(CASES)} casos de mutacion\n")
    failed = 0
    for name, filename, mutate, expected in CASES:
        ok, detail = run_case(filename, mutate, expected)
        print(f"  [{'OK  ' if ok else 'FALLA'}] {name}")
        if not ok:
            print(f"          -> {detail}")
            failed += 1

    proc = subprocess.run([sys.executable, str(VALIDATOR), "--catalog", str(SRC)],
                          capture_output=True, text=True)
    ok = proc.returncode == 0
    print(f"  [{'OK  ' if ok else 'FALLA'}] control negativo: catalogo intacto aprueba")
    if not ok:
        print(proc.stdout)
        failed += 1

    total = len(CASES) + 1
    print(f"\n{total - failed}/{total} casos correctos")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
