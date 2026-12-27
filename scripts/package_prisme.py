#!/usr/bin/env python3
"""Package Prisme for the host desktop, plus an offline library and a source kit."""
import argparse
import hashlib
import os
from pathlib import Path
import platform
import plistlib
import shutil
import subprocess
import sys
import tempfile
import zipfile

from check_prisme import APP, ARCHIVE, PACKAGE, ROOT, VERSION, generate, script_frames


def run(*args, cwd=ROOT):
    subprocess.run([str(a) for a in args], cwd=cwd, check=True)


def macos_icon(app, scratch):
    iconset = scratch / "Prisme.iconset"
    iconset.mkdir()
    for size in (16, 32, 128, 256, 512):
        for scale in (1, 2):
            px = size * scale
            suffix = "@2x" if scale == 2 else ""
            icon = iconset / f"icon_{size}x{size}{suffix}.png"
            subprocess.run(["sips", "-s", "format", "png", "-z", str(px), str(px),
                            APP / "Prisme.svg", "--out", icon], check=True, stdout=subprocess.DEVNULL)
    run("iconutil", "-c", "icns", iconset, "-o", app / "Contents/Resources/Prisme.icns")
    info = app / "Contents/Info.plist"
    data = plistlib.loads(info.read_bytes())
    data["CFBundleIconFile"] = "Prisme.icns"
    info.write_bytes(plistlib.dumps(data))
    # Replacing an icon changes the bundle seal. Use ad hoc signing for this
    # local preview only and never read signing identities or Apple credentials.
    run("codesign", "--force", "--sign", "-", app)
    run("codesign", "--verify", "--deep", "--strict", app)
    run(app / "Contents" / "MacOS" / data["CFBundleExecutable"], "--louvre-check")


def source_kit(output, archive, examples):
    prelude, epilogue = script_frames()
    name = f"Prisme-{VERSION}"
    project = output / (name + ".zip")
    # Only allow reviewed file categories into a public-facing archive.
    selected = [ROOT / rel for rel in (
        "LICENSE", "README.md", "llms.txt", "docs/PRISME.md", "docs/COMPONENTS.md",
        "docs/prisme/gallery.png", "docs/prisme/studio.png", "docs/prisme/pocket.png", "docs/prisme/pocket-wide.png",
        "scripts/check_prisme.py", "scripts/check_prisme_ios.py", "scripts/check_prisme_reference.py",
        "scripts/build_prisme_reference.py", "scripts/package_prisme.py", "scripts/prisme_runtime.py",
        "scripts/ios/BookProbe.swift", "scripts/ios/probe.js", "examples/prisme/Prisme.svg",
        "examples/studio/README.md", "examples/pocket/README.md",
    )]
    selected += [PACKAGE / rel for rel in ("package.toml", "types.luau", "LICENSE", "README.md")]
    selected += sorted((PACKAGE / "src").glob("*.luau"))
    for demo in ("prisme", "studio", "pocket"):
        folder = ROOT / "examples" / demo
        selected += [folder / "louvre.toml", folder / "louvre.lock"]
        for pattern in ("src/*.luau", "tests/*.luau", "tests/*.json", "assets/*.png",
                        "assets/*.svg", "reference/*.luau", "reference/*.html", "reference/*.css", "reference/*.js"):
            selected += sorted(folder.glob(pattern))
    if len(set(selected)) != len(selected) or any(p.is_symlink() or not p.is_file() for p in selected):
        raise ValueError("Unexpected kit contents")
    with zipfile.ZipFile(project, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as out:
        def add(path, content):
            record = zipfile.ZipInfo(f"{name}/{path}")
            record.external_attr = 0o100644 << 16
            record.compress_type = zipfile.ZIP_DEFLATED
            out.writestr(record, content)
        for path in selected:
            add(path.relative_to(ROOT).as_posix(), path.read_bytes())
        add(archive.name, archive.read_bytes())
        add("starter/README.md", f"""# Prisme 离线起步

在此目录中运行 `louvre sync --offline` 和 `louvre dev .`。
把 ../recipes 下任一脚本复制到 src/main.luau 可单独预览组件。
保留随附的 ../{ARCHIVE} 和项目配置，即可离线重建依赖。
[完整说明](../README.md) · [MITNC-1.0](../LICENSE)
""")
        add("starter/louvre.toml", 'entry = "src/main.luau"\n\n[dependencies]\n'
            f'prisme = {{ path = "../{archive.name}" }}\n')
        for key, body in examples.items():
            source = prelude % ("outremer", "light") + body + epilogue
            add(f"recipes/{key}.luau", source)
            if key == "Stepper":
                add("starter/src/main.luau", source)
    return project


def package(cli, path, with_book):
    samples = generate(False)
    path.mkdir(exist_ok=True, parents=True)
    ext = ".app" if sys.platform == "darwin" else ".exe" if os.name == "nt" else ""
    targets = [path / ("Prisme" + ext), path / ARCHIVE, path / f"Prisme-{VERSION}.zip"]
    machine = platform.machine().lower()
    if sys.platform == "darwin":
        targets.append(path / f"Prisme-{VERSION}-macos-{machine}.zip")
    if with_book:
        targets.extend([path / "Prisme.html", path / "Prisme.md"])
    for item in targets:
        if item.exists():
            raise FileExistsError(f"Choose a new output directory or move the existing artifact: {item}")
    with tempfile.TemporaryDirectory(prefix="build-prisme-", dir=path) as temp:
        work = Path(temp)
        app, archive = (work / f.name for f in targets[:2])
        run(cli, "sync", APP, "--locked", "--offline")
        run(cli, "pack", PACKAGE, "-o", archive)
        if hashlib.sha256(archive.read_bytes()).hexdigest() not in (APP / "louvre.lock").read_text():
            raise ValueError("Check the Prisme version in the gallery lock file")
        run(cli, "build", APP, "-o", app)
        if sys.platform == "darwin":
            macos_icon(app, work)
            run("ditto", "-c", "-k", "--norsrc", "--keepParent", app, work / targets[3].name)
        else:
            run(app, "--louvre-check")
        source_kit(work, archive, samples)
        if with_book:
            from build_prisme_reference import assemble
            assemble(cli, work / "Prisme.html")
            shutil.copyfile(ROOT / "docs/COMPONENTS.md", work / "Prisme.md")
        for target in targets:
            (work / target.name).rename(target)
            print(target)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cli", default=os.environ.get("LOUVRE", "louvre"))
    parser.add_argument("-o", "--output", type=Path, default=ROOT / "dist" / "prisme")
    parser.add_argument("--book", action="store_true", help="also generate the interactive HTML reference")
    args = parser.parse_args()
    binary = shutil.which(args.cli)
    if not binary:
        parser.error("Louvre CLI not found")
    package(str(Path(binary).resolve()), args.output.resolve(), args.book)
