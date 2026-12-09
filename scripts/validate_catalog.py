#!/usr/bin/env python3
"""Valida el catalogo declarativo antes de que Terraform planifique.

Implementa el paso 4 del flujo de alta (Plan seccion 9.1): esquema, naming,
duplicados, campos obligatorios e integridad referencial.

Uso:  python scripts/validate_catalog.py [--catalog catalog]
Salida: 0 si el catalogo es valido, 1 si hay errores.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

try:
    import yaml
except ImportError:
    print("ERROR: falta PyYAML. Instala con: pip install pyyaml", file=sys.stderr)
    sys.exit(2)

# Catalogos controlados (estandar de nomenclatura, seccion 4)
ENVIRONMENTS = {"local", "dev", "test", "qa", "stg", "prod", "sandbox", "pilot"}
CRITICALITY = {"tier-1", "tier-2", "tier-3"}
DATA_CLASSIFICATION = {"public", "internal", "confidential", "restricted"}
LIFECYCLE = {"active", "deprecated", "retired", "planned"}
PERMISSIONS = {"pull", "triage", "push", "maintain", "admin"}
VISIBILITY = {"private", "internal", "public"}
COMPONENT_TYPES = {"web", "backend", "mobile", "data", "infrastructure", "automation", "shared"}

# Sintaxis (estandar de nomenclatura, seccion 3)
SLUG_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")

# Deteccion de datos sensibles en nombres y campos libres
FORBIDDEN_RE = [
    (re.compile(r"[\w.+-]+@[\w-]+\.[\w.]+"), "parece un correo electronico"),
    (re.compile(r"(?i)\b(password|passwd|secret|token|api[_-]?key)\b"), "menciona una credencial"),
    (re.compile(r"(?i)gh[pousr]_[A-Za-z0-9]{16,}"), "parece un token de GitHub"),
]

errors: list[str] = []
warnings: list[str] = []


def err(where: str, msg: str) -> None:
    errors.append(f"{where}: {msg}")


def warn(where: str, msg: str) -> None:
    warnings.append(f"{where}: {msg}")


def load(path: Path, key: str):
    if not path.exists():
        err(path.name, "archivo no encontrado")
        return []
    data = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
    if key not in data:
        err(path.name, f"falta la clave raiz '{key}'")
        return []
    items = data[key]
    if not isinstance(items, list):
        err(path.name, f"'{key}' debe ser una lista")
        return []
    return items


def require(item: dict, fields: list[str], where: str) -> None:
    for f in fields:
        value = item.get(f)
        if value is None or (isinstance(value, str) and not value.strip()):
            err(where, f"falta el campo obligatorio '{f}'")


def check_enum(item: dict, field: str, allowed: set, where: str, required: bool = True) -> None:
    value = item.get(field)
    if value is None:
        if required:
            err(where, f"falta '{field}'")
        return
    if value not in allowed:
        err(where, f"'{field}' = '{value}' no pertenece al catalogo controlado {sorted(allowed)}")


def check_slug(value: str, where: str, field: str) -> None:
    if not isinstance(value, str) or not SLUG_RE.match(value):
        err(where, f"'{field}' = '{value}' no cumple la sintaxis minusculas-ascii-con-guion")


def github_team_slug(name: str) -> str:
    """Slug que GitHub deriva del nombre de un equipo (no se puede fijar a mano)."""
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


def scan_sensitive(item: dict, where: str) -> None:
    for key, value in item.items():
        if not isinstance(value, str):
            continue
        for pattern, reason in FORBIDDEN_RE:
            if pattern.search(value):
                err(where, f"el campo '{key}' {reason}: prohibido en el catalogo (estandar de nomenclatura seccion 3)")


def check_duplicates(items: list, key: str, where: str) -> None:
    seen = set()
    for item in items:
        value = item.get(key)
        if value in seen:
            err(where, f"'{key}' duplicado: {value}")
        seen.add(value)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--catalog", default="catalog", help="Directorio del catalogo")
    args = parser.parse_args()

    base = Path(args.catalog)

    departments = load(base / "departments.yaml", "departments")
    teams = load(base / "teams.yaml", "teams")
    products = load(base / "products.yaml", "products")
    repositories = load(base / "repositories.yaml", "repositories")
    bindings = load(base / "access-bindings.yaml", "access_bindings")

    if errors:
        report()
        return 1

    # ---------------- Departments
    check_duplicates(departments, "id", "departments.yaml")
    for d in departments:
        where = f"department '{d.get('id')}'"
        require(d, ["id", "name", "owner"], where)
        check_slug(d.get("id", ""), where, "id")
        check_enum(d, "status", LIFECYCLE, where, required=False)
        scan_sensitive(d, where)

    dept_ids = {d.get("id") for d in departments}

    # ---------------- Teams
    check_duplicates(teams, "id", "teams.yaml")
    check_duplicates(teams, "slug", "teams.yaml")
    for t in teams:
        where = f"team '{t.get('id')}'"
        require(t, ["id", "name", "slug", "department_id"], where)
        check_slug(t.get("id", ""), where, "id")
        check_slug(t.get("slug", ""), where, "slug")
        derived = github_team_slug(str(t.get("name", "")))
        if t.get("name") and t.get("slug") and derived != t.get("slug"):
            err(where, f"el slug '{t.get('slug')}' no coincide con el que GitHub deriva del nombre: '{derived}'")
        check_enum(t, "status", LIFECYCLE, where, required=False)
        scan_sensitive(t, where)
        if t.get("department_id") not in dept_ids:
            err(where, f"department_id '{t.get('department_id')}' no existe en departments.yaml")

    team_ids = {t.get("id") for t in teams}
    active_team_ids = {t.get("id") for t in teams if t.get("status", "active") == "active"}

    # ---------------- Products
    check_duplicates(products, "id", "products.yaml")
    component_index: dict[str, set] = {}
    for p in products:
        where = f"product '{p.get('id')}'"
        require(p, ["id", "name", "department_id", "product_owner"], where)
        check_slug(p.get("id", ""), where, "id")
        check_enum(p, "criticality", CRITICALITY, where)
        check_enum(p, "lifecycle", LIFECYCLE, where)
        scan_sensitive(p, where)
        if p.get("department_id") not in dept_ids:
            err(where, f"department_id '{p.get('department_id')}' no existe")
        comps = p.get("components", []) or []
        ids = set()
        for c in comps:
            cwhere = f"{where} componente '{c.get('id')}'"
            require(c, ["id", "name", "component_type"], cwhere)
            check_slug(c.get("id", ""), cwhere, "id")
            check_enum(c, "component_type", COMPONENT_TYPES, cwhere)
            if c.get("id") in ids:
                err(cwhere, "id de componente duplicado dentro del producto")
            ids.add(c.get("id"))
        component_index[p.get("id")] = ids

    product_ids = set(component_index)

    # ---------------- Repositories
    check_duplicates(repositories, "name", "repositories.yaml")
    for r in repositories:
        where = f"repository '{r.get('name')}'"
        require(r, ["name", "product_id", "owner_team", "description"], where)
        check_slug(r.get("name", ""), where, "name")
        check_enum(r, "visibility", VISIBILITY, where, required=False)
        check_enum(r, "criticality", CRITICALITY, where)
        check_enum(r, "lifecycle", LIFECYCLE, where)
        check_enum(r, "data_classification", DATA_CLASSIFICATION, where, required=False)
        scan_sensitive(r, where)

        if r.get("product_id") not in product_ids:
            err(where, f"product_id '{r.get('product_id')}' no existe en products.yaml")
        elif r.get("component_id") and r["component_id"] not in component_index[r["product_id"]]:
            err(where, f"component_id '{r['component_id']}' no existe en el producto '{r['product_id']}'")

        owner = r.get("owner_team")
        if owner not in team_ids:
            err(where, f"owner_team '{owner}' no existe en teams.yaml")
        elif owner not in active_team_ids:
            err(where, f"owner_team '{owner}' no esta activo: un repositorio no puede quedar sin owner efectivo")

        for t in r.get("topics", []) or []:
            if not re.match(r"^[a-z0-9][a-z0-9-]{0,49}$", str(t)):
                err(where, f"topic '{t}' no cumple la sintaxis de GitHub")

        if r.get("visibility") == "public":
            warn(where, "visibilidad publica: requiere aprobacion explicita (Plan seccion 10)")

    repo_names = {r.get("name") for r in repositories}
    managed_repos = {r.get("name") for r in repositories if r.get("lifecycle") != "retired"}

    # ---------------- Access bindings
    seen_pairs = set()
    for b in bindings:
        where = f"binding '{b.get('team_id')} -> {b.get('repository')}'"
        require(b, ["team_id", "repository", "permission", "justification"], where)
        check_enum(b, "permission", PERMISSIONS, where)
        scan_sensitive(b, where)

        if b.get("team_id") not in active_team_ids:
            err(where, f"team_id '{b.get('team_id')}' no existe o no esta activo")
        if b.get("repository") not in repo_names:
            err(where, f"repository '{b.get('repository')}' no existe en repositories.yaml")
        elif b.get("repository") not in managed_repos:
            err(where, f"repository '{b.get('repository')}' esta retirado: no admite bindings")

        pair = (b.get("team_id"), b.get("repository"))
        if pair in seen_pairs:
            err(where, "binding duplicado: un equipo solo puede tener un permiso por repositorio")
        seen_pairs.add(pair)

        if b.get("permission") == "admin":
            warn(where, "permiso 'admin' por equipo: revision reforzada y justificacion obligatoria (Plan seccion 9.2)")

    # ---------------- Reglas de gobierno transversales
    for r in repositories:
        if r.get("lifecycle") == "retired":
            continue
        if not any(b.get("repository") == r.get("name") for b in bindings):
            warn(f"repository '{r.get('name')}'", "no tiene ningun binding: quedaria sin acceso de equipo")

    for t in teams:
        if t.get("status", "active") != "active":
            continue
        if not any(b.get("team_id") == t.get("id") for b in bindings):
            warn(f"team '{t.get('id')}'", "equipo activo sin ningun binding")

    report()
    return 1 if errors else 0


def report() -> None:
    if warnings:
        print(f"AVISOS ({len(warnings)}):")
        for w in warnings:
            print("  !", w)
        print()
    if errors:
        print(f"ERRORES ({len(errors)}):")
        for e in errors:
            print("  x", e)
        print()
        print("Catalogo INVALIDO: corrige los errores antes del plan.")
    else:
        print("Catalogo valido: esquema, naming, duplicados e integridad referencial correctos.")


if __name__ == "__main__":
    sys.exit(main())
