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


def check_search(page, name, engine):
    """One stable focus surface, including when the preview moves into a modal."""
    editor = page.locator(f'[data-handle="{name}"]')
    frame = page.locator(f'[data-handle="{name}.search-frame"]')
    clear = page.locator(f'[data-handle="{name}.clear"]')
    expect(editor).to_have_attribute("role", "searchbox")
    frame.evaluate("el => el.scrollIntoView({block:'center'})")
    box = frame.bounding_box()
    frame.click(position={"x": 16, "y": 20})  # click the glyph, not the editor
    expect(editor).to_be_focused()
    assert editor.evaluate("""n => {
        const child=getComputedStyle(n), parent=getComputedStyle(n.parentElement);
        return child.outlineStyle==='none' && child.boxShadow==='none' && !parseFloat(child.borderWidth)
            && parent.boxShadow!=='none' && parent.borderColor!==parent.backgroundColor
            && n.parentElement.matches(':focus-within');
    }"""), name
    assert frame.bounding_box() == box, name
    if engine == "chromium" and name == "query":
        # Chromium's IME path issues real composition events. A draft must not
        # reach Luau, clear the current selection or submit the search early.
        session = page.context.new_cdp_session(page)
        session.send("Input.imeSetComposition", {"text": "shi", "selectionStart": 3, "selectionEnd": 3})
        expect(editor).to_have_value("shi")
        expect(clear).to_be_disabled()
        session.send("Input.insertText", {"text": "石膏像"})
        session.detach()
        expect(editor).to_have_value("石膏像")
    else:
        editor.fill("雕塑")
    expect(clear).to_be_enabled()
    assert frame.bounding_box() == box, name
    clear.click()
    expect(editor).to_be_focused()
    expect(editor).to_have_value("")
    expect(clear).to_be_disabled()
    editor.fill("画廊")
    expect(clear).to_be_enabled()
    clear.press("Enter")
    expect(editor).to_be_focused()
    expect(editor).to_have_value("")
    # Clear before the worker has time to enable the action, then type again.
    editor.evaluate("""n => {
        n.value='墨'; n.dispatchEvent(new Event('input',{bubbles:true}));
        n.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',bubbles:true,cancelable:true}));
        n.value='水墨'; n.dispatchEvent(new Event('input',{bubbles:true}));
    }""")
    expect(clear).to_be_enabled()
    expect(editor).to_have_value("水墨")
    editor.press("Escape")
    expect(editor).to_be_focused()
    expect(editor).to_have_value("")
    expect(clear).to_be_disabled()
    editor.blur()
    expect(frame).to_have_css("box-shadow", "none")


def check_catalog(page, engine):
    target = page.locator
    query = target("#query")
    forms = target("#categories button").nth(2)
    forms.click()
    expect(page).to_have_url(re.compile(r"#collection/forms$"))
    expect(target(".tile:visible")).to_have_count(9)
    forms.press("ArrowRight")
    expect(target("#categories button").nth(3)).to_have_attribute("aria-pressed", "true")
    page.keyboard.press("ArrowLeft")
    expect(forms).to_be_focused()
    page.keyboard.press("/")
    expect(query).to_be_focused()
    query.fill("Search  clearable")
    expect(target(".tile:visible")).to_have_count(1)
    query.press("Enter")
    expect(target("#detail")).to_be_visible()
    expect(page).to_have_url(re.compile(r"#component/Search$"))
    page.click("#share")
    link = page.evaluate("window.testCopy")
    assert link.startswith(("http://", "https://")) and link.endswith("#component/Search"), link
    check_search(page, "query", engine)
    expect(target("#detail")).to_be_visible()  # Escape cleared the field first
    target("#stage input").fill("保留输入")
    expect(target('#stage [data-handle="query.clear"]')).to_be_enabled()
    page.go_back()
    expect(target("#detail")).to_be_hidden()
    expect(query).to_be_focused()
    expect(query).to_have_value("Search  clearable")
    expect(target('[data-name="Search"] input')).to_have_value("保留输入")
    page.go_forward()
    expect(target("#detail")).to_be_visible()
    expect(target("#stage input")).to_have_value("保留输入")
    page.keyboard.press("Escape")
    expect(target("#detail")).to_be_hidden()
    expect(page).to_have_url(re.compile(r"#collection/forms$"))
    page.click("#reset-query")
    expect(query).to_be_focused()
    expect(query).to_have_value("")
    expect(target(".tile:visible")).to_have_count(9)
    query.fill("Stepper")
    expect(target("#empty")).to_be_visible()
    page.click("#clear")
    expect(query).to_have_value("Stepper")
    expect(target('[data-name="Stepper"]')).to_be_visible()
    query.press("Escape")
    expect(query).to_be_focused()
    expect(query).to_have_value("")
    # A copied link should work even with no previous click in this tab.
    page.evaluate("location.hash='#component/CommandPalette'")
    expect(target("#component-title")).to_contain_text("CommandPalette")
    check_search(page, "cmd.search", engine)
    page.click("#detail [data-close]")
    expect(target("#detail")).to_be_hidden()
    expect(page).to_have_url(re.compile(r"#collection/navigation$"))
    page.click("#categories button:first-child")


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

    search = page.locator('[data-handle="query"]')
    page.locator(".tile[data-name=Search] .search-frame").tap(position={"x": 15, "y": 18})
    expect(search).to_be_focused()
    search.fill("群青")
    clear = page.locator('[data-handle="query.clear"]')
    expect(clear).to_be_enabled()
    clear.tap()
    expect(search).to_have_value("")
    expect(search).to_be_focused()
    search.blur()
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
        widths = (1512, 1440, 1301, 1121, 1024, 961, 936, 820, 781, 780, 640, 636, 414, 390, 360, 320)
        for width in widths:
            page.set_viewport_size({"width": width, "height": 860})
            page.wait_for_function("""() => {
                const root = document.querySelector('#pocket-view > div');
                const lens = document.querySelector('#pocket-lens');
                return root && Math.abs(root.getBoundingClientRect().width - lens.clientWidth) < 2;
            }""")
            overflow = page.evaluate("""() => {
                const tiles = [...document.querySelectorAll('.tile,.categories,.bar,.filter,.steps,.palette-section,.terminal,.pocket-plate,.responsive-show')];
                const overflow = [document.documentElement,...tiles].filter(n=>n.scrollWidth>n.clientWidth+1)
                    .map(n=>[n.className||n.tagName,n.scrollWidth,n.clientWidth]);
                const input=document.querySelector('#query'), ctx=document.createElement('canvas').getContext('2d');
                ctx.font=getComputedStyle(input).font;
                const text=ctx.measureText(input.placeholder).width;
                if (text>input.clientWidth+1) overflow.push(['placeholder',text,input.clientWidth]);
                return overflow;
            }""")
            assert not overflow, (width, overflow)
        page.set_viewport_size({"width": 1270, "height": 830})

        def handle(name):
            return target('[data-handle="' + name + '"]')

        # Shift+Tab can place a focused control behind a sticky category bar.
        handle("guide").evaluate("""n => {
            const bar=document.querySelector('header').offsetHeight;
            window.scrollBy(0,n.getBoundingClientRect().top - bar - 16);
        }""")
        target('[data-name="TabBar"] .tile-title').evaluate("n=>n.focus({preventScroll:true})")
        page.keyboard.press("Shift+Tab")
        # WebKit on macOS may restrict Tab to text controls. Option+Tab
        # includes buttons without changing the user's keyboard preferences.
        if engine.name == "webkit" and sys.platform == "darwin" and handle("query").evaluate("n=>n===document.activeElement"):
            target('[data-name="TabBar"] .tile-title').evaluate("n=>n.focus({preventScroll:true})")
            page.keyboard.press("Alt+Shift+Tab")
        expect(handle("guide")).to_be_focused()
        assert handle("guide").evaluate("""el=>{
            const rect=el.getBoundingClientRect();
            return el.contains(document.elementFromPoint(rect.x+rect.width/2,rect.y+rect.height/2));
        }""")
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
        check_search(page, "query", engine.name)
        check_search(page, "cmd.search", engine.name)
        for field in ("name", "notes", "tags.input", "quota.input"):
            handle(field).focus()
            assert handle(field).evaluate("""el=>getComputedStyle(el).boxShadow!=='none'
                && getComputedStyle(el).outlineStyle==='none'"""), field
        handle("language.zh").press("ArrowRight")
        expect(handle("language.fr")).to_be_focused()
        handle("language.fr").press("Space")
        expect(handle("language.fr")).to_have_attribute("aria-pressed", "true")
        handle("notes").fill("多行\nLuau")
        handle("room").press("ArrowDown")
        expect(handle("room")).to_have_attribute("aria-expanded", "true")
        expect(handle("room.item.sculpture")).to_be_focused()
        page.keyboard.press("ArrowDown")
        expect(handle("room.item.painting")).to_be_focused()
        page.keyboard.press("Escape")
        expect(handle("room")).to_be_focused()
        expect(handle("room")).to_have_attribute("aria-expanded", "false")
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
        expect(handle("rename.input")).to_be_focused()
        handle("rename.input").fill("夜色")
        handle("rename.input").press("Enter")
        expect(target("[data-name=InlineEdit] .demo")).to_contain_text("夜色")
        handle("rename.edit").click()
        handle("rename.input").fill("草稿")
        handle("rename.input").press("Escape")
        expect(handle("rename.edit")).to_be_focused()
        expect(target("[data-name=InlineEdit] .demo")).to_contain_text("夜色")
        handle("rename.edit").click()
        handle("rename.input").fill("撤回")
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
        check_catalog(page, engine.name)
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
        print(f"{engine.name} passed {mode}: {len(widths)} widths, grouped focus, clear, keyboard, deep links, incremental updates, mobile navigation, Git + release + offline install, {len(recipes)} sources, 5 downloads")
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
