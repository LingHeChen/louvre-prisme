#!/usr/bin/env python3
"""Verify generated examples, then let Louvre UI build the complete Luau application."""
import argparse
from pathlib import Path
import shutil
import subprocess
import tempfile

from check_prisme import APP, ROOT, generate


def assemble(cli, dest, site=False):
    generate(False)
    out = dest.parent if site else dest
    subprocess.run([cli, "sync", APP, "--offline", "--locked"], check=True)
    command = [cli, "build", APP, "--web", "-o", out, "--force"]
    if not site:
        command.append("--single-file")
    subprocess.run(command, check=True)


def bundle(cli, dest, offline):
    """Prepare the static gallery and all three standalone apps in a new directory."""
    if dest.exists() or dest.is_symlink():
        raise FileExistsError(f"Choose a new destination for the site bundle: {dest}")
    dest.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dest.parent, prefix=".prisme-") as folder:
        site = Path(folder) / "site"
        assemble(cli, site / "index.html", site=True)
        for name in ("Prisme", "Pocket", "Studio"):
            project = ROOT / "examples" / name.lower()
            if project != APP:
                sync = [cli, "sync", project, "--locked"]
                if offline or name == "Pocket":
                    sync.append("--offline")
                subprocess.run(sync, check=True)
            subprocess.run([cli, "build", project, "--web", "--single-file",
                            "-o", site / f"{name}.html"], check=True)
        site.rename(dest)
    print("Site ready:", dest)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cli", default="louvre")
    target = parser.add_mutually_exclusive_group()
    target.add_argument("-o", "--output", type=Path, default=ROOT / "dist/prisme/Prisme.html")
    target.add_argument("--site", type=Path, metavar="DIR", help="build a static website in a dedicated directory")
    target.add_argument("--bundle", type=Path, metavar="DIR",
                        help="build the gallery plus Prisme.html, Pocket.html and Studio.html in a new directory")
    parser.add_argument("--offline", action="store_true", help="use cached Studio dependencies with --bundle")
    options = parser.parse_args()
    binary = shutil.which(options.cli)
    if not binary:
        parser.error("Louvre CLI not found")
    cli = str(Path(binary).resolve())
    if options.bundle:
        try:
            bundle(cli, options.bundle, options.offline)
        except FileExistsError as error:
            parser.error(str(error))
    else:
        dest = options.site / "index.html" if options.site else options.output
        assemble(cli, dest, site=bool(options.site))
