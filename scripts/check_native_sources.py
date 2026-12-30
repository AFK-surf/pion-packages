"""Enforce the platform-specific C source boundary in package manifests."""

from pathlib import Path
import subprocess
import tomllib


ROOT = Path(__file__).resolve().parents[1]
ACCEL_MANIFEST = "packages/crypto_accel/pion.toml"
ACCEL_TARGETS = {
    "amd64_sysv", "amd64_apple", "amd64_win", "android_x64",
    "arm64", "arm64_apple", "ios_arm64", "ios_sim_arm64", "android_arm64",
}


def check_link(path, link, section=()):
    for key, value in link.items():
        if key in {"c_source", "c_sources"} and (
            path != ACCEL_MANIFEST or len(section) != 1 or section[0] not in ACCEL_TARGETS
        ):
            raise SystemExit(f"{path}: native C source in [{'.'.join(('link', *section))}]")
        if isinstance(value, dict):
            check_link(path, value, (*section, key))


def main():
    paths = subprocess.check_output(["git", "ls-files", "-z", "--", "*pion.toml"], cwd=ROOT)
    for raw_path in filter(None, paths.split(b"\0")):
        path = raw_path.decode()
        with (ROOT / path).open("rb") as manifest:
            check_link(path, tomllib.load(manifest).get("link", {}))


if __name__ == "__main__":
    main()
