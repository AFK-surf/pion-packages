"""Package directory of the repository home page, rendered from catalog.json."""

from pathlib import Path

from doc_lib.schema import DocError, key_order, read_json, repo_path, schema_version
from gen_catalog import CATEGORIES

OUTPUTS = ("README.md",)
SOURCES = ("catalog.json",)


def registered(root):
    catalog = read_json(root / "catalog.json")
    schema_version(catalog["schema_version"], 1)
    packages = key_order(catalog["packages"], "name")
    if not packages or catalog["package_count"] != len(packages):
        raise DocError(f"catalog.json: package_count is {catalog['package_count']}, "
                       f"found {len(packages)} packages")
    return packages


def unregistered(root, packages):
    """Return package directories in the tree that have no registry entry."""
    known = {package["subdir"] for package in packages}
    found = (path.parent.relative_to(root).as_posix() for path in root.glob("packages/*/pion.toml"))
    return sorted(set(found) - known)


def validate(root):
    categories = {key for key, _ in CATEGORIES}
    packages = registered(root)
    key_order(packages, "subdir")
    for package in packages:
        name, subdir = package["name"], str(repo_path(package["subdir"]))
        if package["category"] not in categories:
            raise DocError(f"{name}: unknown category {package['category']!r}")
        if not (root / subdir / "pion.toml").is_file():
            raise DocError(f"{name}: missing {subdir}/pion.toml")


def links(items):
    return " · ".join(f"[`{name}`]({subdir})" for name, subdir in items)


def render(root):
    packages = registered(root)
    lines = [f"共 {len(packages)} 个注册包。", ""]
    for category, title in CATEGORIES:
        items = [(p["name"], p["subdir"]) for p in packages if p["category"] == category]
        if items:
            lines += [f"### {title.split(' / ')[-1]}（{len(items)}）", "", links(items), ""]
    pending = unregistered(root, packages)
    if pending:
        lines += [f"### 未注册（{len(pending)}）", "",
                  "以下目录尚未进入 Registry，不能用 `pionc add` 安装。", "",
                  links((Path(subdir).name, subdir) for subdir in pending), ""]
    return {"README.md": "\n".join(lines[:-1]) + "\n"}
