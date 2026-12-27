#!/usr/bin/env python3
"""Test the self-contained offline book or the hosted edition with same-origin assets."""
import argparse
import hashlib
import os
import sys
from pathlib import Path
import re
from tempfile import TemporaryDirectory

from playwright.sync_api import expect, sync_playwright

from check_prisme import APP, ARCHIVE, INSTALL, PREBUILT, ROOT, generate, manual as handbook, script_frames


def limit_requests(page, url, errors):
    # Require the offline book to be self-contained. The static site may only
    # use resources from its own directory, including its dedicated worker.
    local = url.startswith("file:")
    folder = url.rsplit("/", 1)[0] + "/"
    requests = []

    def intercept(route):
        resource = route.request.url
        if local or not resource.startswith(folder):
            errors.append(resource[:120])
            route.abort()
        else:
            requests.append(resource)
            route.continue_()
    page.route(re.compile("^https?:"), intercept)
    return requests


def touch_test(browser, url, engine):
    # Use browser touch events and hit testing as well as DOM actions in the iOS probe.
    page = browser.new_page(has_touch=True, is_mobile=True, reduced_motion="reduce",
                            viewport={"width": 320, "height": 568})
    page.set_default_timeout(6000)
    errors = []
    limit_requests(page, url, errors)
    page.on("pageerror", lambda exc: errors.append(str(exc)))
    page.goto(url, wait_until="domcontentloaded", timeout=60000)
    page.wait_for_selector("#shelf[aria-busy=false]", timeout=60000)
    lens = page.locator("#pocket-lens")

    def item(name):
        return page.locator('[data-handle="pocket.' + name + '"]')

    def frame(layout):
        expect(page.locator("#pocket")).to_have_attribute("data-layout", layout)
        expect(item("tab.rooms" if layout == "phone" else "rail.rooms")).to_be_visible()
        page.wait_for_function("""() => {
            const lens = document.querySelector("#pocket-lens");
            const root = document.querySelector("#pocket-view > div");
            return root && Math.abs(root.clientWidth-lens.clientWidth)<2
                   && Math.abs(root.clientHeight-lens.clientHeight)<2;
        }""")
        lens.evaluate("""node => {
            const bar = document.querySelector('header').getBoundingClientRect().bottom;
            window.scrollBy(0,node.getBoundingClientRect().top-bar-5);
        }""")
        size = lens.bounding_box()
        assert size["y"] + size["height"] <= page.viewport_size["height"] + 1, size
        for button in lens.locator("button").all():
            rect = button.bounding_box()
            assert min(rect["width"], rect["height"]) >= 43.99, rect

    frame("phone")
    item("room.2").tap()
    item("save").tap()
    expect(item("save")).to_contain_text("取消收藏")
    item("nav.back").tap()
    item("tab.saved").tap()
    expect(item("room.1")).to_have_count(0)
    page.set_viewport_size({"width": 874, "height": 402})
    frame("tablet")
    expect(item("room.2")).to_be_visible()
    expect(item("room.1")).to_have_count(0)
    item("rail.visit").tap()
    item("edit").tap()
    item("slot.minute.plus").tap()
    expect(item("slot.minute.value")).to_contain_text("45")
    item("done").tap()
    page.set_viewport_size({"width": 390, "height": 844})
    frame("phone")
    expect(item("tab.visit")).to_have_attribute("aria-pressed", "true")
    expect(lens).to_contain_text("10:45")
    assert not errors, errors
    page.close()
    print(f"{engine} passed touch input, short viewport, 44-point targets and auto layout")


def verify(engine, page_url, recipes, downloads):
    env = os.environ.copy()
    if engine.name == "firefox" and sys.platform == "darwin":
        # Keep profile discovery inside the test directories, even on Macs
        # where no interactive browser profile has ever been created.
        home = downloads / "firefox"
        for child in ("Library/Application Support/Firefox/Profiles", "Library/Caches/Firefox/Profiles",
                      "Library/Preferences", "Downloads", "Desktop", "Documents"):
            (home / child).mkdir(parents=True, exist_ok=True)
        env.update(HOME=str(home), CFFIXED_USER_HOME=str(home))
    browser = engine.launch(headless=True, timeout=20000, env=env)
    try:
        # WebKit's network-offline switch also prevents loading file:// on
        # some builds. Block network requests explicitly in every engine.
        local = page_url.startswith("file:")
        page = browser.new_page(offline=local and engine.name != "webkit", reduced_motion="reduce",
                                viewport={"width": 1280, "height": 870})
        page.set_default_timeout(6000)
        page.add_init_script("""Object.defineProperty(navigator, 'clipboard', {
            value: {writeText: async value => {window.testCopy = value;}}, configurable:true
        })""")
        page.add_init_script("""{
            window.updates = [];
            const Original = window.Worker;
            window.Worker = class extends Original {
                constructor(...args) {
                    super(...args);
                    this.addEventListener('message', event => {
                        if (event.data.result) window.updates.push(event.data.result.root.map(item => item.id));
                    });
                }
            };
        }""")
        errors = []
        page.on("pageerror", lambda exc: errors.append(str(exc)))
        requests = limit_requests(page, page_url, errors)
        page.goto(page_url, wait_until="domcontentloaded", timeout=60000)
        target = page.locator
        page.wait_for_selector("#shelf[aria-busy=false]", timeout=60000)
        expect(target("#pictures img.on")).to_have_count(1, timeout=60000)
        assert target("#pictures img.on").evaluate("img => img.naturalWidth > 0")
        if not local:
            assert not any(r.endswith(("grenat.png", "malachite.png")) for r in requests), requests
        assert not target("#load-error").inner_text(), target("#load-error").inner_text()
        expect(target(".tile .demo > [data-kind]")).to_have_count(len(recipes))
        page.click("#expand")
        expect(target(".tile:visible")).to_have_count(len(recipes))
        for width in (1440, 1024, 936, 820, 780, 640, 414, 360, 320):
            page.set_viewport_size({"width": width, "height": 860})
            page.wait_for_function("""() => {
                const root = document.querySelector('#pocket-view > div');
                const lens = document.querySelector('#pocket-lens');
                return root && Math.abs(root.getBoundingClientRect().width - lens.clientWidth) < 2;
            }""")
            overflow = page.evaluate("""() => {
                const tiles = [...document.querySelectorAll('.tile,.categories,.bar,.filter,.steps,.palette-section,.terminal,.pocket-plate,.responsive-show')];
                return [document.documentElement,...tiles].filter(n=>n.scrollWidth>n.clientWidth+1)
                    .map(n=>[n.className||n.tagName,n.scrollWidth,n.clientWidth]);
            }""")
            assert not overflow, (width, overflow)
        page.set_viewport_size({"width": 1270, "height": 830})

        def handle(name):
            return target('[data-handle="' + name + '"]')

        handle("join").click()
        expect(handle("join")).to_contain_text("1")
        assert page.evaluate("updates.some(ids => ids.length === 1 && ids[0] === 'demo.Button')")
        handle("view.list").click()
        expect(handle("view.list")).to_have_attribute("aria-pressed", "true")
        handle("people.minus").click()
        expect(handle("people.minus")).to_be_disabled()
        handle("guide").click()
        expect(handle("guide")).to_have_attribute("aria-checked", "false")
        handle("calendar").click()
        expect(handle("calendar")).to_have_attribute("aria-checked", "false")
        handle("query").fill("群青与大理石")
        expect(handle("query.clear")).to_be_enabled()
        handle("query.clear").click()
        expect(handle("query")).to_have_value("")
        handle("notes").fill("多行\nLuau")
        handle("room").click()
        expect(handle("room.item.craft")).to_be_disabled()
        handle("room.item.painting").click()
        expect(handle("room")).to_contain_text("绘画厅")
        expect(handle("room.item.painting")).to_have_count(0)
        handle("light").press("ArrowRight")
        expect(target('[data-name=Slider] .demo')).to_contain_text("66%")
        handle("date.year.plus").click()
        expect(handle("date.day.value")).to_have_text("28 日")
        handle("time.minute.plus").click()
        expect(handle("time.hour.value")).to_have_text("00 时")
        for draft in ("999", "not-a-number"):
            handle("quota.input").fill(draft)
            handle("quota.input").press("Enter")
            expect(handle("quota.input")).to_have_value("60")
        handle("tags.input").fill(" 意大利 ")
        expect(handle("tags.add")).to_be_disabled()
        handle("tags.input").fill(" 黄铜 ")
        expect(handle("tags.add")).to_be_enabled()
        handle("tags.input").press("Enter")
        expect(handle("tags.remove.3")).to_be_visible()
        handle("rename.edit").click()
        handle("rename.input").fill("夜色")
        handle("rename.input").press("Enter")
        expect(target("[data-name=InlineEdit] .demo")).to_contain_text("夜色")
        handle("rename.edit").click()
        handle("rename.input").fill("草稿")
        handle("rename.cancel").click()
        expect(target("[data-name=InlineEdit] .demo")).to_contain_text("夜色")
        handle("show.sort").click()
        handle("sort.item.name").click()
        expect(handle("show.sort")).to_contain_text("按名称")
        handle("record.retry").click()
        expect(target("[data-name=QueryState] .demo")).to_contain_text("展签已就绪")

        # A single Luau session must retain state when its container changes.
        page.click("#phone")
        expect(handle("pocket.tab.rooms")).to_be_visible()
        handle("pocket.room.2").click()
        handle("pocket.save").click()
        expect(handle("pocket.save")).to_contain_text("取消收藏")
        page.click("#tablet")
        handle("pocket.rail.saved").click()
        expect(handle("pocket.room.1")).to_have_count(0)
        expect(handle("pocket.room.2")).to_be_visible()
        handle("pocket.rail.visit").click()
        handle("pocket.edit").click()
        handle("pocket.slot.minute.plus").click()
        handle("pocket.done").click()
        page.click("#phone")
        expect(handle("pocket.tab.visit")).to_have_attribute("aria-pressed", "true")
        expect(target("#pocket-view")).to_contain_text("10:45")
        page.click("#forward")
        expect(target("#pictures img:nth-child(2).on")).to_have_count(1, timeout=60000)
        assert target("#pictures img.on").evaluate("img => img.naturalWidth > 0")
        page.click("#theme")
        expect(target("html")).to_have_attribute("data-mode", "dark")
        expect(target("[data-token=accent]")).to_contain_text("#FFA5B2")
        expect(handle("notes")).to_have_value("多行\nLuau")
        expect(handle("join")).to_contain_text("1")
        page.click("[data-token=accent]")
        assert page.evaluate("window.testCopy") == "#FFA5B2"
        target("#query").fill("未收录的控件")
        expect(target("#empty")).to_be_visible()
        page.click("#clear")
        target("#query").fill("分段")
        target("#query").press("Enter")
        expect(target("#component-title")).to_contain_text("Segmented")
        expect(target("#stage [aria-pressed=true]")).to_contain_text("列表")
        page.keyboard.press("Escape")
        expect(target("#detail")).to_be_hidden()
        target("#query").fill("")
        page.click("#expand")
        page.click('[data-name=Button] .tile-title')
        prelude, epilogue = script_frames()
        copied = {}
        for name, body in recipes.items():
            expected = prelude % ("grenat", "dark") + body + epilogue
            copied[name] = expected
        for _ in recipes:
            name = target("#component-title").inner_text().split()[0]
            assert target("#snippet").text_content() == copied.pop(name), name
            page.click("#next")
        assert not copied
        page.click("#copy")
        assert page.evaluate("window.testCopy") == target("#snippet").text_content()

        def get(selector, filename):
            with page.expect_download(timeout=10000) as event:
                target(selector).first.click()
            event.value.save_as(downloads / filename)
            return (downloads / filename).read_bytes()

        script = get("#save","main.luau")
        assert script.decode() == target("#snippet").text_content()
        page.keyboard.press("Escape")
        pack = get("[data-package]", "prisme.lvpk")
        assert hashlib.sha256(pack).hexdigest() in (APP/"louvre.lock").read_text(encoding="utf-8")
        prefix = "louvre new prisme-demo\ncd prisme-demo\n"
        online, offline = prefix + INSTALL, prefix + "louvre add prisme --path ../" + ARCHIVE
        for mode, command in (("github", online), ("prebuilt", prefix + PREBUILT), ("offline", offline)):
            if mode != "github":
                page.click("#" + mode)
            expect(target("#" + mode)).to_have_attribute("aria-pressed", "true")
            assert target("#install-commands").text_content() == command
            page.click("#install-copy")
            assert page.evaluate("window.testCopy") == command
        manual = get("#manual", "Prisme.md").decode()
        assert manual == handbook(recipes, "grenat", "dark")
        assert 0 < manual.index(online) < manual.index(offline)
        page.click("#github")
        assert target("#install-commands").text_content() == online
        pocket = (ROOT / "examples/pocket/src/main.luau").read_text(encoding="utf-8")
        themed = pocket.replace("P.theme()", 'P.theme{scheme="grenat",mode="dark"}')
        assert get("#pocket-code", "pocket.luau").decode() == themed
        scripts = re.findall(r"\x60{3}luau\n(.*?)\n\x60{3}", manual, re.S)
        assert scripts == [(prelude % ("grenat", "dark") + body + epilogue).rstrip()
                           for body in recipes.values()]
        entry = get("#starter","first.luau")
        assert entry.decode() == prelude % ("grenat","dark") + recipes["Stepper"] + epilogue
        assert not errors, errors
        mode = "offline" if local else "served"
        print(f"{engine.name} passed {mode}: 9 widths, incremental updates, mobile navigation, Git + release + offline install, {len(recipes)} sources, 5 downloads")
        if engine.name != "firefox":
            touch_test(browser, page_url, engine.name)
    finally:
        browser.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("page", type=Path, nargs="?", default=ROOT / "dist/prisme/Prisme.html")
    parser.add_argument("--site-url", help="test a running site instead of a local HTML file")
    parser.add_argument("--browser", choices=["chromium","firefox","webkit"], action="append")
    args = parser.parse_args()
    if args.site_url and not args.site_url.startswith(("http://", "https://")):
        parser.error("Expected an HTTP(S) site URL")
    examples = generate(False)
    with TemporaryDirectory(prefix="prisme-downloads-") as temp, sync_playwright() as browsers:
        for browser in args.browser or ["chromium"]:
            verify(getattr(browsers, browser), args.site_url or args.page.resolve().as_uri(), examples, Path(temp))
