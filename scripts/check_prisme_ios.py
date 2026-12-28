#!/usr/bin/env python3
"""Verify the HTML book or standalone Pocket in iOS Simulator’s WKWebView."""
import argparse
import json
from pathlib import Path
import platform
import plistlib
import shutil
import subprocess
import tempfile
import time

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
IDENTIFIER = "org.louvre-ui.test.PrismeBookProbe"


def call(*args, **kwargs):
    return subprocess.check_output([str(a) for a in args], text=True, **kwargs).strip()


def sim(*args):
    return call("xcrun", "simctl", *args, timeout=180)


def build(folder, html):
    bundle = folder / "BookProbe.app"
    bundle.mkdir()
    swift = HERE / "ios/BookProbe.swift"
    sdk = call("xcrun", "--sdk", "iphonesimulator", "--show-sdk-path")
    call("xcrun", "--sdk", "iphonesimulator", "swiftc", "-parse-as-library", "-sdk", sdk,
         "-target", platform.machine() + "-apple-ios16.0-simulator",
         "-module-cache-path", folder / "cache", swift, "-o", bundle / "BookProbe", timeout=240)
    info = dict(CFBundleIdentifier=IDENTIFIER, CFBundleName="BookProbe", CFBundleExecutable="BookProbe",
                CFBundleShortVersionString="1.0", CFBundleVersion="1", CFBundlePackageType="APPL",
                UIDeviceFamily=[1, 2], MinimumOSVersion="16.0", UILaunchScreen={},
                UIApplicationSceneManifest={"UIApplicationSupportsMultipleScenes": False},
                UISupportedInterfaceOrientations=["UIInterfaceOrientationPortrait",
                    "UIInterfaceOrientationLandscapeRight", "UIInterfaceOrientationLandscapeLeft"])
    (bundle / "Info.plist").write_bytes(plistlib.dumps(info))
    shutil.copyfile(html, bundle / "Prisme.html")
    shutil.copyfile(HERE / "ios/probe.js", bundle / "probe.js")
    call("codesign", "--force", "--sign", "-", bundle)
    return bundle


def exercise(model, runtime, bundle, out, pocket):
    # Never boot, install into, orient or erase an existing personal simulator.
    udid = sim("create", "Ephemeral Prisme check", "com.apple.CoreSimulator.SimDeviceType." + model, runtime)
    try:
        print("Booting", model, flush=True)
        sim("bootstatus", udid, "-b")
        sim("install", udid, bundle)
        data = Path(sim("get_app_container", udid, IDENTIFIER, "data")) / "Documents"
        sim("launch", udid, IDENTIFIER, "pocket" if pocket else "book")
        phases = ["portrait", "column" if model.startswith("iPad") else "landscape", "restored"]
        until = time.monotonic() + 150
        while time.monotonic() < until:
            if (data / "error.txt").exists():
                raise RuntimeError((data / "error.txt").read_text()[:1500])
            if phases and (data / (phases[0] + ".txt")).exists():
                phase = phases.pop(0)
                summary = (data / (phase + ".txt")).read_text(encoding="utf-8")
                sim("io", udid, "screenshot", out / f"{model}-{phase}.png")
                (data / (phase + ".ack")).touch()
                print(model, phase, summary, flush=True)
                (out / f"{model}-{phase}.txt").write_text(summary, encoding="utf-8")
            if not phases and (data / "done.txt").exists():
                return
            time.sleep(0.15)
        raise TimeoutError(f"Missing simulator results from {model}")
    except Exception:
        subprocess.run(["xcrun", "simctl", "io", udid, "screenshot", str(out / f"{model}-failure.png")])
        raise
    finally:
        subprocess.run(["xcrun", "simctl", "shutdown", udid], timeout=90)
        sim("delete", udid)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("book", type=Path, nargs="?", default=ROOT / "dist/prisme/Prisme.html")
    parser.add_argument("--pocket", action="store_true", help="test the standalone Pocket HTML instead of the gallery")
    parser.add_argument("--model", action="append", help="simctl device type suffix, repeatable")
    parser.add_argument("--output", type=Path, default=ROOT / "target/ios-prisme")
    args = parser.parse_args()
    runtimes = [r for r in json.loads(sim("list", "runtimes", "-j"))["runtimes"]
                if r["isAvailable"] and ".iOS-" in r["identifier"] and int(r["version"].split(".")[0]) >= 16]
    if not runtimes:
        parser.error("Install an iOS 16 or newer Simulator runtime")
    runtime = max(runtimes, key=lambda r: tuple(map(int, r["version"].split("."))))["identifier"]
    args.output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="prisme-ios-") as scratch:
        bundle = build(Path(scratch), args.book)
        for model in args.model or ["iPhone-17", "iPad-mini-A17-Pro"]:
            exercise(model, runtime, bundle, args.output, args.pocket)


if __name__ == "__main__":
    main()
