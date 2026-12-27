"""Assemble the book from pinned Luau Web and Louvre UI sources (MITNC-1.0).
Worker shim adapted from LingHeChen/louvre-ui site/_docs/lab_build.py.
No sibling Git checkout or upstream Python execution required.
"""
from functools import lru_cache
from hashlib import sha256
from pathlib import Path
import re
import tarfile
from urllib.request import urlopen
import zipfile

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / "target/docs-deps"
REV = "eef51567e61776b862014e34b37a7a35bf517003"
SOURCES = "705fc286f6a6c1c7b77f3f224c8b854f37d380d74286883269424dd8b6d111bf"
ARCHIVE = "luau-web-1.5.1.tgz"
SHA256 = "4be7763e4c96039b3f4638554f65fc1059d3e191b01e2e32932de08bba1b6386"
URL = f"https://registry.npmjs.org/luau-web/-/{ARCHIVE}"


def fetch(path, url, limit):
    if not path.is_file():
        path.parent.mkdir(exist_ok=True, parents=True)
        with urlopen(url, timeout=60) as response:
            data = response.read(limit + 1)
        if len(data) > limit:
            raise ValueError(f"Unexpected size from {url}")
        path.write_bytes(data)
    return path


@lru_cache(maxsize=1)
def sources():
    # Hash the selected sources, not GitHub's platform-dependent ZIP metadata.
    archive = fetch(CACHE / f"louvre-ui-{REV}.zip",
                    f"https://codeload.github.com/LingHeChen/louvre-ui/zip/{REV}", 24_000_000)
    allowed = {"crates/core/src/vm.rs", "site/_docs/lab/host.luau", "site/_docs/lab/render.js",
               "site/_docs/lab/LUAU-LICENSE.txt", "LICENSE"}
    tree = {}
    digest = sha256()
    with zipfile.ZipFile(archive) as z:
        for member in sorted(z.namelist()):
            name = member.partition("/")[2]
            if name not in allowed and not re.fullmatch(r"crates/core/luau/(?:runtime/)?\w+\.luau", name):
                continue
            if name in tree or len(tree) >= 100 or z.getinfo(member).file_size > 2_000_000:
                raise ValueError("Unexpected contents of Louvre UI source archive")
            blob = z.read(member)
            digest.update(name.encode() + b"\0" + sha256(blob).digest())
            tree[name] = blob.decode("utf-8")
    if digest.hexdigest() != SOURCES:
        raise ValueError(f"Incorrect Louvre UI sources, check {archive}")
    return tree


def dependency():
    archive = fetch(CACHE / ARCHIVE, URL, 1_500_000)
    if sha256(archive.read_bytes()).hexdigest() != SHA256:
        raise ValueError(f"Unexpected digest for {archive}")
    return archive


def runtime():
    tree = sources()
    vm = tree["crates/core/src/vm.rs"]
    modules = re.findall(r'include_str!\("\.\./luau/runtime/(\w+)\.luau"\)', vm)
    if not modules or set(modules) != {Path(p).stem for p in tree if "/luau/runtime/" in p}:
        raise ValueError("Check the Luau module load order")
    chunks = []
    for name in modules:
        source = tree[f"crates/core/luau/runtime/{name}.luau"]
        chunks.append(f'modules["./runtime/{name}"] = (function()\n{source}\nend)()')
        if name == "snapshot":
            chunks.append('modules["./snapshot"] = modules["./runtime/snapshot"]')
    source = tree["crates/core/luau/ui.luau"]
    chunks.append("local function makeUI(...)\n" + source + "\nend")
    host = tree["site/_docs/lab/host.luau"]
    if host.count("return json({") != 1 or host.count("local function nextTimer()") != 1:
        raise ValueError("Check the Prisme frame adapter after upgrading Louvre UI")
    patch = (ROOT / "examples/prisme/reference/frame.luau").read_text(encoding="utf-8")
    host = host.replace("return json({", "return packFrame({")
    host = host.replace("local function nextTimer()", patch + "\nlocal function nextTimer()")
    return host.replace("-- @louvre-core@", "\n".join(chunks))


def asyncify_in_worker(source):
    # luau-web 1.5.1 ships a single-file WASM image. Its Asyncify glue uses the same
    # web loader in a window and worker, but the generated assertion excludes all
    # workers. Support only our dedicated worker. Never run a user's VM on the page.
    guard = (b'assert(!ENVIRONMENT_IS_WORKER,"worker environment detected but not enabled at build time '
             b'(add `worker` to `-sENVIRONMENT` to enable)");')
    if source.count(guard) != 1 or b"ENVIRONMENT_IS_WEB||ENVIRONMENT_IS_WORKER" not in source:
        raise ValueError("Re-check Asyncify worker support when upgrading Luau Web")
    dedicated = (b'assert(!ENVIRONMENT_IS_WORKER||(typeof DedicatedWorkerGlobalScope==="function"'
                 b'&&globalThis instanceof DedicatedWorkerGlobalScope),"Expected a dedicated Luau worker");')
    return source.replace(guard, dedicated)


def generate(out):
    tree = sources()
    out.mkdir(exist_ok=True, parents=True)
    (out / "render.js").write_text(tree["site/_docs/lab/render.js"], encoding="utf-8")
    with tarfile.open(dependency()) as files:
        for file in ("index.js", "lib/Luau.Web.Asyncify.js"):
            dest = out / "engine" / file
            dest.parent.mkdir(parents=True, exist_ok=True)
            member = files.getmember("package/src/" + file)
            if not member.isfile() or member.size > 2_000_000:
                raise ValueError(f"Invalid JS bundle: {file}")
            content = files.extractfile(member).read()
            if file.endswith(".Asyncify.js"):
                content = asyncify_in_worker(content)
            dest.write_bytes(content)
        licenses = "Luau Web 1.5.1 · https://github.com/xNasuni/luau-web\n\n"
        licenses += "Louvre UI adapts the Asyncify loader for execution in a dedicated Web Worker.\n\n"
        licenses += files.extractfile("package/LICENSE").read().decode("utf-8")
    licenses += "\n\nLuau · https://github.com/luau-lang/luau\n\n"
    licenses += tree["site/_docs/lab/LUAU-LICENSE.txt"]
    licenses += "\n\nLouvre UI · https://github.com/LingHeChen/louvre-ui\n\n"
    licenses += tree["LICENSE"]
    (out / "licenses.txt").write_text(licenses, encoding="utf-8")
