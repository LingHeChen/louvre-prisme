#!/usr/bin/env python3
"""Verify generated examples, then let Louvre UI build the complete Luau application."""
import argparse
from pathlib import Path
import shutil
import subprocess

from check_prisme import APP, ROOT, generate


def assemble(cli, dest, site=False):
    generate(False)
    out = dest.parent if site else dest
    subprocess.run([cli, "sync", APP, "--offline", "--locked"], check=True)
    command = [cli, "build", APP, "--web", "-o", out, "--force"]
    if not site:
        command.append("--single-file")
    subprocess.run(command, check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cli", default="louvre")
    target = parser.add_mutually_exclusive_group()
    target.add_argument("-o", "--output", type=Path, default=ROOT / "dist/prisme/Prisme.html")
    target.add_argument("--site", type=Path, metavar="DIR", help="build a static website in a dedicated directory")
    options = parser.parse_args()
    binary = shutil.which(options.cli)
    if not binary:
        parser.error("Louvre CLI not found")
    dest = options.site / "index.html" if options.site else options.output
    assemble(str(Path(binary).resolve()), dest, site=bool(options.site))
