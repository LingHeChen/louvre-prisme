#!/usr/bin/env python3
"""Assemble the offline book or static site. Runtime code is shared with the web playground."""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory

from check_prisme import APP, ARCHIVE, INSTALL, PACKAGE, PREBUILT, REPO, ROOT, VERSION, generate, intro, metadata, script_frames

import prisme_runtime as lab_build

BOOK = APP / "reference"
POCKET = ROOT / "examples/pocket/src/main.luau"


def read(path):
    return path.read_text(encoding="utf-8")


def js(obj):
    return json.dumps(obj, ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c")


def data_url(path, kind):
    return f"data:{kind};base64," + base64.b64encode(path.read_bytes()).decode("ascii")


def app_source(recipes):
    # Only the reviewed Luau sources in this repository are compiled. No code
    # typed or sent by a page visitor enters the compiler or the module loader.
    names = ("base", "theme", "icons", "actions", "choice", "forms", "surfaces", "detail",
             "layout", "mobile", "navigation", "pickers", "editing", "feedback", "index")
    source = ['local files = {ui=require("ui")}',
              'local function load(name) return assert(files[name], "unknown module " .. name) end']
    for name in names:
        code = read(PACKAGE / "src" / f"{name}.luau")
        key = "prisme" if name == "index" else "./" + name
        source.append(f'files["{key}"]=(function(require)\n{code}\nend)(load)')
    source.append("local samples=(function(require)\n" + read(APP / "src" / "samples.luau") + "\nend)(load)")
    source.append('local ui, P = files.ui, files.prisme\nP.theme()\nlocal root={}')
    pocket, sep, _ = read(POCKET).partition("-- Desktop host")
    if not sep:
        raise ValueError("Missing desktop boundary in Pocket")
    source.append("local pocket = (function(require)\n" + pocket + "\nreturn pocket end)(load)")
    source.append("""
local width = ui.state(340)
local height = ui.state(500)
local view = pocket(width,height)
table.insert(root,ui.Slider{id="lens.width",min=248,max=940,model=width})
table.insert(root,ui.Slider{id="lens.height",min=182,max=500,model=height})
table.insert(root,ui.component{key="lens",render=function()
    return ui.Column{id="demo.Pocket",view}
end})
""")
    for name in recipes:
        source.append(f'table.insert(root, ui.component{{key="tile.{name}", render=function() '
                      f'return ui.Column{{id="demo.{name}", samples.{name}}} end}})')
    source.append('''
for _,scheme in ipairs({"outremer","grenat","malachite"}) do
    for _,mode in ipairs({"light","dark"}) do
        table.insert(root,ui.Button{id=scheme.."."..mode,
            onClick=function() P.theme{scheme=scheme,mode=mode} end})
    end
end
return ui.app{width=800,height=650,root=ui.Column(root)}
''')
    return "\n".join(source)


def make_worker(engine, recipes):
    # Package the docs site's Asyncify fallback into one classic worker. It runs
    # on file:// too, since there are no relative imports, fetches or CDN calls.
    wasm = read(engine / "lib" / "Luau.Web.Asyncify.js")
    facade = read(engine / "index.js")
    if "export default Module;" not in wasm or "var Luau = {" not in facade:
        raise ValueError("Review the offline bindings after a luau-web upgrade")
    shim = "\nlet InternalLuauWasmModule=Module\n" + facade[facade.index("var Luau = {"):]
    # Local-file origins can reject module workers even for a same-page Blob.
    # Drop only the module wrapper, preserving the compiled interpreter.
    wasm = wasm.replace("export default Module;", "").replace("import.meta.url", "self.location.href")
    shim = shim[:shim.rindex("export {")]
    payload = "\nconst hostChunk=" + js(lab_build.runtime()) + ", samplesChunk=" + js(app_source(recipes)) + ";\n"
    return wasm + shim + payload + read(BOOK / "worker.js")


def assemble(cli, dest, site=False):
    recipes = generate(False)
    prelude, epilogue = script_frames()
    with TemporaryDirectory(prefix="prisme-book-") as temp:
        work = Path(temp)
        lab = work / "lab"
        lab_build.generate(lab)
        archive = work / ARCHIVE
        subprocess.run([cli, "pack", PACKAGE, "-o", archive], check=True, capture_output=True)
        digest = hashlib.sha256(archive.read_bytes()).hexdigest()
        if digest not in read(APP / "louvre.lock"):
            raise ValueError("Run louvre update prisme --offline in the gallery first")
        assets = APP / "assets"
        categories = re.search(r'local groups=(\{[^\n]+\})', read(APP / "src/collection.luau"))[1]
        groups = json.loads("[" + categories[1:-1] + "]")
        # Keep a single offline file. A hosted edition caches the worker
        # and large, unchanged artwork independently of the HTML and recipes.
        dest.parent.mkdir(parents=True, exist_ok=True)
        def artwork(source):
            if not site:
                return data_url(source, "image/png")
            shutil.copyfile(source, dest.parent / source.name)
            return source.name

        interpreter = make_worker(lab / "engine", recipes)
        worker_path = None
        if site:
            worker_hash = hashlib.sha256(interpreter.encode()).hexdigest()[:16]
            worker_path = f"prisme-worker-{worker_hash}.js"
            (dest.parent / worker_path).write_text(interpreter, encoding="utf-8")
            (dest.parent / ".nojekyll").write_bytes(b"")
            shutil.copyfile(ROOT / "docs/COMPONENTS.md", dest.parent / "Prisme.md")
            shutil.copyfile(ROOT / "llms.txt", dest.parent / "llms.txt")
            shutil.copyfile(lab / "licenses.txt", dest.parent / "licenses.txt")
            shutil.copyfile(archive, dest.parent / ARCHIVE)
        data = dict(groups=groups, prebuilt=PREBUILT, pocket=read(POCKET), intro=intro(), entries=metadata(recipes), prelude=prelude, epilogue=epilogue,
                    pictures=[artwork(assets / f"{name}.png")
                              for name in ("outremer","grenat","malachite")],
                    archive=ARCHIVE if site else data_url(archive, "application/octet-stream"), filename=archive.name,
                    digest=digest, licenses=read(lab / "licenses.txt"),
                    workerPath=worker_path, worker=None if site else interpreter)
        wordmark = read(assets / "prisme.svg").replace('fill="#19191C"', 'fill="currentColor"')
        fields = {"STUDIO":artwork(ROOT / "docs/prisme/studio.png"),
                  "LOCAL":"'self' " if site else "",
                  "COUNT":str(len(recipes)), "VERSION":VERSION, "INSTALL":INSTALL, "REPO":REPO, "ICON":data_url(APP / "Prisme.svg","image/svg+xml"), "WORDMARK":wordmark, "STYLE":read(BOOK/"reference.css"), "PAYLOAD":js(data),
                  "SCRIPT": read(lab/"render.js")+"\n" + read(BOOK/"preview.js")+"\n" + read(BOOK/"manual.js")}
        content = re.sub(r"@@([A-Z]+)@@", lambda match: fields[match[1]], read(BOOK / "index.html"))
        dest.write_text(content, encoding="utf-8")
    print(f"{'Site entry' if site else 'Offline book'} {dest} ({dest.stat().st_size:,} bytes)")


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
