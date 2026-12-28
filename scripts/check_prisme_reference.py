#!/usr/bin/env python3
"""Test the self-contained offline book or the hosted edition with same-origin assets."""
import argparse
import hashlib
import json
import os
import shutil
import sys
from pathlib import Path
import re
from tempfile import TemporaryDirectory
from time import monotonic

from playwright.sync_api import expect, sync_playwright

from check_prisme import APP, ARCHIVE, INSTALL, PREBUILT, ROOT, generate, manual as handbook, run, script_frames


def until(page, predicate, arg=None, timeout=8):
    """Evaluate directly through Playwright. wait_for_function needs CSP unsafe-eval."""
    deadline = monotonic() + timeout
    while not page.evaluate(predicate, arg):
        if monotonic() > deadline:
            raise AssertionError(f"Timed out at {page.viewport_size} waiting for {predicate}")
        page.wait_for_timeout(30)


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
    editor = page.locator(f'[data-control="{name}"]')
    frame = page.locator(f'[data-control="{name}.search-frame"]')
    clear = page.locator(f'[data-control="{name}.clear"]')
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
    query = target("[data-control=\"book.query\"]")
    forms = target("#lv-categories button").nth(2)
    forms.click()
    expect(page).to_have_url(re.compile(r"#collection/forms$"))
    expect(target("article:visible")).to_have_count(9)
    forms.press("ArrowRight")
    expect(target("#lv-categories button").nth(3)).to_have_attribute("aria-pressed", "true")
    page.keyboard.press("ArrowLeft")
    expect(forms).to_be_focused()
    page.keyboard.press("/")
    expect(query).to_be_focused()
    query.fill("Search  clearable")
    expect(target("article:visible")).to_have_count(1)
    query.press("Enter")
    expect(target("dialog[open]")).to_be_visible()
    expect(page).to_have_url(re.compile(r"#component/Search$"))
    page.click("[data-control=\"detail.share\"]")
    until(page, "window.testCopy?.endsWith('#component/Search')")
    link = page.evaluate("window.testCopy")
    assert link.startswith(("http://", "https://")) and link.endswith("#component/Search"), link
    check_search(page, "query", engine)
    expect(target("dialog[open]")).to_be_visible()  # Escape cleared the field first
    target("[data-control=\"detail.stage\"] input").fill("保留输入")
    expect(target('[data-control=\"detail.stage\"] [data-control="query.clear"]')).to_be_enabled()
    page.go_back()
    expect(target("dialog[open]")).to_be_hidden()
    expect(query).to_be_focused()
    expect(query).to_have_value("Search  clearable")
    expect(target('[data-control=\"demo.Search\"] input')).to_have_value("保留输入")
    page.go_forward()
    expect(target("dialog[open]")).to_be_visible()
    expect(target("[data-control=\"detail.stage\"] input")).to_have_value("保留输入")
    page.keyboard.press("Escape")
    expect(target("dialog[open]")).to_be_hidden()
    expect(page).to_have_url(re.compile(r"#collection/forms$"))
    page.click("[data-control=\"book.clear\"]")
    expect(query).to_be_focused()
    expect(query).to_have_value("")
    expect(target("article:visible")).to_have_count(9)
    query.fill("Stepper")
    expect(target("[data-control=\"book.reset\"]")).to_be_visible()
    page.click("[data-control=\"book.reset\"]")
    expect(query).to_have_value("Stepper")
    expect(target('[data-control=\"demo.Stepper\"]')).to_be_visible()
    query.press("Escape")
    expect(query).to_be_focused()
    expect(query).to_have_value("")
    # A copied link should work even with no previous click in this tab.
    page.evaluate("location.hash='#component/CommandPalette'")
    expect(target("[data-control=\"detail.head\"] h2")).to_contain_text("CommandPalette")
    check_search(page, "cmd.search", engine)
    page.click("[data-control=\"detail.close\"]")
    expect(target("dialog[open]")).to_be_hidden()
    expect(page).to_have_url(re.compile(r"#collection/navigation$"))
    page.click("#lv-categories button:first-child")


def touch_test(browser, url, engine):
    # Use browser touch events and hit testing as well as DOM actions in the iOS probe.
    page = browser.new_page(has_touch=True, is_mobile=True, reduced_motion="reduce",
                            viewport={"width": 320, "height": 568})
    page.set_default_timeout(6000)
    errors = []
    limit_requests(page, url, errors)
    page.on("pageerror", lambda exc: errors.append(str(exc)))
    page.goto(url, wait_until="domcontentloaded", timeout=60000)
    page.wait_for_selector("#louvre[aria-busy=false] #lv-shelf", timeout=60000)
    lens = page.locator("#lv-lens")

    def item(name):
        return page.locator('[data-control="pocket.' + name + '"]')

    def frame(layout):
        expect(page.locator(f'[data-control="device.{layout}"]')).to_have_attribute("aria-pressed", "true")
        expect(item("tab.rooms" if layout == "phone" else "rail.rooms")).to_be_visible()
        until(page, """() => {
            const lens = document.querySelector("#lv-lens");
            const root = document.querySelector("#lv-lens > div");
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

    search = page.locator('[data-control="query"]')
    page.locator("[data-control=\"query.search-frame\"]").tap(position={"x": 15, "y": 18})
    expect(search).to_be_focused()
    search.fill("群青")
    clear = page.locator('[data-control="query.clear"]')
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


def replay_steps(page, sequence, errors, *, gallery=False):
    def control(name):
        return page.locator(f'[data-control="{name}"]')

    for number, step in enumerate(sequence, 1):
        op, name = step["op"], step["id"]
        node = control("book.theme" if gallery and name == "theme" else name)
        try:
            if op == "expect":
                expect(node).to_have_count(1 if step.get("present", True) else 0)
                if "disabled" in step:
                    if step["disabled"]:
                        expect(node).to_be_disabled()
                    else:
                        expect(node).to_be_enabled()
                if "checked" in step:
                    key = "aria-checked" if node.get_attribute("aria-checked") is not None else "aria-pressed"
                    expect(node).to_have_attribute(key, str(step["checked"]).lower())
                if "text" in step:
                    expect(node).to_have_text(step["text"])
                if "value" in step:
                    expect(node).to_have_value(str(step["value"]))
            elif op == "row":
                row = node.locator(f'[role="row"][aria-rowindex="{step["index"] + 1}"]')
                expect(row.locator('[role="gridcell"]').first).to_have_text(step["key"])
                row.click()
                expect(row).to_have_attribute("aria-selected", "true")
            elif op == "press" and gallery and name.startswith("entry."):
                expect(control("demo." + name[6:])).to_be_visible()
            elif op == "press":
                node.evaluate("el=>el.scrollIntoView({block:'center',behavior:'instant'})")
                if node.is_disabled():
                    node.evaluate("el=>el.click()")  # DOM must ignore presses on a disabled control.
                else:
                    node.click()
            elif op == "input":
                node.fill(step["text"])
            elif op == "value":
                node.fill(str(step["value"]))
            elif op == "submit":
                node.press("Enter")
            else:
                raise AssertionError(step)
        except Exception as exc:
            raise AssertionError((number, step, page.locator("#louvre-error").all_text_contents(), errors)) from exc


def replay_demos(browser, url):
    """Use the native Pocket and Studio test cases directly, including table row keys."""
    for name, test, width in (("Pocket", "tour", 390), ("Studio", "flow", 1190)):
        target = url.rsplit("/", 1)[0] + "/" + name + ".html"
        local = target.startswith("file:")
        page = browser.new_page(reduced_motion="reduce", viewport={"width": width, "height": 790},
                                offline=local and browser.browser_type.name != "webkit")
        errors = []
        page.on("pageerror", lambda exc: errors.append(str(exc)))
        requests = limit_requests(page, target, errors)
        page.set_default_timeout(8000)
        page.goto(target, wait_until="domcontentloaded", timeout=60000)
        page.wait_for_selector("#louvre[aria-busy=false] [data-control]", timeout=60000)
        expect(page.locator("html")).to_have_attribute("lang", "zh-CN")
        sequence = json.loads((ROOT / "examples" / name.lower() / "tests" / (test + ".json")).read_text(encoding="utf-8"))
        replay_steps(page, sequence, errors)
        for size in (320, 390, 750, 1080, 1366):
            page.set_viewport_size({"width": size, "height": 724})
            if name == "Pocket":
                target_id = "rail.rooms" if size >= 600 else "tab.rooms"
                expect(page.locator(f'[data-control="pocket.{target_id}"]')).to_be_visible()
            else:
                expect(page.locator('[data-control="art.title"]')).to_have_text("玻璃花园")
                # Web resize must update the same table without losing its selection.
                expect(page.locator('[role="row"][aria-selected="true"]')).to_contain_text("A05")
            until(page, "document.documentElement.scrollWidth <= innerWidth")
        expect(page.locator("#louvre-error")).to_have_count(0)
        assert not errors and len(requests) <= (0 if local else 1), (errors, requests)
        print(f"{browser.browser_type.name} replayed {len(sequence)} {name} steps and 5 sizes")
        page.close()


def replay_components(browser, url):
    """Drive the Web widgets with the same operations and assertions as the native gallery."""
    page = browser.new_page(reduced_motion="reduce", viewport={"width": 1350, "height": 900})
    page.set_default_timeout(7000)
    errors = []
    limit_requests(page, url, errors)
    page.on("pageerror", lambda exc: errors.append(str(exc)))
    page.goto(url + "#collection", wait_until="domcontentloaded", timeout=60000)

    def control(name):
        return page.locator(f'[data-control="{name}"]')

    control("book.expand").click(timeout=60000)
    expect(page.locator("article")).to_have_count(60)

    def events(name):
        return json.loads((APP / "tests" / (name + ".json")).read_text(encoding="utf-8"))

    # The desktop examples are opened in a single inspector. In the book,
    # the same UI nodes are mounted inside each card, so navigate by its ID.
    basic = events("controls")

    def index(name):
        return next(i for i, item in enumerate(basic) if item.get("id") == name)

    sequence = basic[index("room"):index("filter.clear")] + [basic[index("favorite")]]
    sequence += basic[index("join"):next(i for i, item in enumerate(basic) if item["op"] == "shortcut")]
    sequence += events("extended")[1:]  # already on the collection page

    replay_steps(page, sequence, errors, gallery=True)
    assert not errors, errors
    expect(page.locator("html")).to_have_attribute("data-mode", "dark")
    expect(page.locator("#louvre-error")).to_have_count(0)
    page.close()
    print(f"{browser.browser_type.name} replayed {len(sequence)} shared gallery steps")


def verify_exports(browser, cli, downloads, entries):
    """Install the verified download into a clean project and run each script offline."""
    with TemporaryDirectory(prefix="prisme-exports-") as folder:
        root = Path(folder)
        app = root / "starter"
        env = {**os.environ, "LOUVRE_HOME": str(root / "profile")}
        shutil.copyfile(downloads / "prisme.lvpk", root / ARCHIVE)
        run(cli, "new", app.name, cwd=root, env=env)
        run(cli, "add", "prisme", "--path", "../" + ARCHIVE, cwd=app, env=env)
        run(cli, "sync", "--locked", "--offline", cwd=app, env=env)
        page = browser.new_page(reduced_motion="reduce", viewport={"width": 770, "height": 700})
        errors = []
        limit_requests(page, root.as_uri(), errors)
        page.on("pageerror", lambda exc: errors.append(str(exc)))
        page.on("console", lambda m: errors.append(m.text[:250]) if m.type == "error" else None)
        for name, source in entries.items():
            (app / "src/main.luau").write_text(source, encoding="utf-8")
            target = root / (name + ".html")
            run(cli, "build", ".", "--web", "--single-file", "-o", target, cwd=app, env=env)
            page.goto(target.as_uri(), wait_until="domcontentloaded")
            expect(page.locator("#louvre")).to_have_attribute("aria-busy", "false", timeout=12000)
            problem = page.locator("#louvre-error")
            assert not problem.count(), (name, problem.text_content())
            assert page.locator("#louvre [data-kind]").count() and not errors, (name, errors)
        page.close()
        print(f"{browser.browser_type.name} ran {len(entries)} single-file exports using the downloaded package")


def verify(engine, page_url, recipes, downloads, cli=None, demos=False):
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
                        const ids=[];
                        function visit(node) {
                            if (!node) return;
                            if (node.id?.startsWith("demo.")) ids.push(node.id);
                            for (let i=1;i in node;i++) visit(node[i]);
                        }
                        if (event.data.frame) visit(event.data.frame.root);
                        window.updates.push(ids);
                    });
                }
            };
        }""")
        errors = []
        page.on("pageerror", lambda exc: errors.append(str(exc)))
        requests = limit_requests(page, page_url, errors)
        page.goto(page_url, wait_until="domcontentloaded", timeout=60000)
        target = page.locator
        page.wait_for_selector("#louvre[aria-busy=false] #lv-shelf", timeout=60000)
        expect(target("#lv-artwork")).to_have_count(1, timeout=60000)
        until(page, "document.querySelector('#lv-artwork').naturalWidth>0")
        if not local:
            assert len(set(r for r in requests if r.endswith(".webp"))) == 1, requests
        expect(target("#louvre-error")).to_have_count(0)
        expect(target("article")).to_have_count(12)
        page.click("[data-control=\"book.expand\"]")
        expect(target("article:visible")).to_have_count(len(recipes))
        expect(target('article [data-control^="demo."] > [data-kind]')).to_have_count(len(recipes))
        widths = (1512, 1440, 1301, 1121, 1024, 961, 936, 820, 781, 780, 640, 636, 414, 390, 360, 320)
        for width in widths:
            page.set_viewport_size({"width": width, "height": 860})
            until(page, """() => {
                const span = innerWidth - 2*(innerWidth<480?14:innerWidth<740?22:innerWidth<1080?32:Math.floor(innerWidth*.055));
                if (Math.abs(document.querySelector('#lv-shelf').clientWidth-Math.min(1360,span))>1) return false;
                const root = document.querySelector('#lv-lens > div');
                const lens = document.querySelector('#lv-lens');
                return root && Math.abs(root.getBoundingClientRect().width - lens.clientWidth) < 2;
            }""")
            overflow = page.evaluate("""() => {
                const tiles = [...document.querySelectorAll('article,#lv-categories,header,footer,section,nav,[data-control]')];
                const overflow = [document.documentElement,...tiles].filter(n=>n instanceof HTMLElement && n.scrollWidth>n.clientWidth+1)
                    .map(n=>[n.dataset.control||n.tagName,n.scrollWidth,n.clientWidth]);
                const input=document.querySelector('[data-control=\"book.query\"]'), ctx=document.createElement('canvas').getContext('2d');
                ctx.font=getComputedStyle(input).font;
                const text=ctx.measureText(input.placeholder).width;
                if (text>input.clientWidth+1) overflow.push(['placeholder',text,input.clientWidth]);
                return overflow;
            }""")
            assert not overflow, (width, overflow)
        page.set_viewport_size({"width": 1270, "height": 830})
        until(page, "document.querySelector('#lv-shelf').clientWidth>=1100")

        def handle(name):
            return target('[data-control="' + name + '"]')

        # Shift+Tab can place a focused control behind a sticky category bar.
        handle("guide").evaluate("""n => {
            const bar=document.querySelector('header').offsetHeight;
            window.scrollBy(0,n.getBoundingClientRect().top - bar - 16);
        }""")
        target('[data-control=\"code.TabBar\"]').evaluate("n=>n.focus({preventScroll:true})")
        page.keyboard.press("Shift+Tab")
        # WebKit on macOS may restrict Tab to text controls. Option+Tab
        # includes buttons without changing the user's keyboard preferences.
        if engine.name == "webkit" and sys.platform == "darwin" and handle("query").evaluate("n=>n===document.activeElement"):
            target('[data-control=\"code.TabBar\"]').evaluate("n=>n.focus({preventScroll:true})")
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
        expect(target('[data-control=\"demo.Slider\"]')).to_contain_text("66%")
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
        expect(target("[data-control=\"demo.InlineEdit\"]")).to_contain_text("夜色")
        handle("rename.edit").click()
        handle("rename.input").fill("草稿")
        handle("rename.input").press("Escape")
        expect(handle("rename.edit")).to_be_focused()
        expect(target("[data-control=\"demo.InlineEdit\"]")).to_contain_text("夜色")
        handle("rename.edit").click()
        handle("rename.input").fill("撤回")
        handle("rename.cancel").click()
        expect(target("[data-control=\"demo.InlineEdit\"]")).to_contain_text("夜色")
        handle("show.sort").click()
        handle("sort.item.name").click()
        expect(handle("show.sort")).to_contain_text("按名称")
        handle("record.retry").click()
        expect(target("[data-control=\"demo.QueryState\"]")).to_contain_text("展签已就绪")

        # A single Luau session must retain state when its container changes.
        page.click("[data-control=\"device.phone\"]")
        expect(handle("pocket.tab.rooms")).to_be_visible()
        handle("pocket.room.2").click()
        handle("pocket.save").click()
        expect(handle("pocket.save")).to_contain_text("取消收藏")
        page.click("[data-control=\"device.tablet\"]")
        handle("pocket.rail.saved").click()
        expect(handle("pocket.room.1")).to_have_count(0)
        expect(handle("pocket.room.2")).to_be_visible()
        handle("pocket.rail.visit").click()
        handle("pocket.edit").click()
        handle("pocket.slot.minute.plus").click()
        handle("pocket.done").click()
        page.click("[data-control=\"device.phone\"]")
        expect(handle("pocket.tab.visit")).to_have_attribute("aria-pressed", "true")
        expect(target("#lv-lens")).to_contain_text("10:45")
        page.click("[data-control=\"art.next\"]")
        expect(target("#lv-artwork[alt*=红色]")).to_have_count(1, timeout=60000)
        until(page, "document.querySelector('#lv-artwork').naturalWidth>0")
        page.click('[data-control="art.next"]')
        expect(target("#lv-artwork[alt*=绿色]")).to_have_count(1)
        until(page, "document.querySelector('#lv-artwork').naturalWidth>0")
        if not local:
            assert len(set(r for r in requests if r.endswith(".webp"))) == 3, requests
        page.click('[data-control="art.prev"]')
        expect(target("#lv-artwork[alt*=红色]")).to_have_count(1)
        page.click("[data-control=\"book.theme\"]")
        expect(target("html")).to_have_attribute("data-mode", "dark")
        expect(target("[data-control=\"token.accent\"]")).to_contain_text("#FFA5B2")
        expect(handle("notes")).to_have_value("多行\nLuau")
        expect(handle("join")).to_contain_text("1")
        page.click("[data-control=\"token.accent\"]")
        until(page, "window.testCopy === '#FFA5B2'")
        check_catalog(page, engine.name)
        target("[data-control=\"book.query\"]").fill("未收录的控件")
        expect(target("[data-control=\"book.reset\"]")).to_be_visible()
        page.click("[data-control=\"book.reset\"]")
        target("[data-control=\"book.query\"]").fill("分段")
        target("[data-control=\"book.query\"]").press("Enter")
        expect(target("[data-control=\"detail.head\"] h2")).to_contain_text("Segmented")
        expect(target("[data-control=\"detail.stage\"] [aria-pressed=true]")).to_contain_text("列表")
        page.keyboard.press("Escape")
        expect(target("dialog[open]")).to_be_hidden()
        target("[data-control=\"book.query\"]").fill("")
        page.click("[data-control=\"book.expand\"]")
        page.click('[data-control=\"code.Button\"]')
        expect(page).to_have_title(re.compile(r"^Button · "))
        expect(handle("detail.snippet").locator("code span").first).to_have_text("local")
        handle("detail.next").press("ArrowRight")
        expect(handle("detail.head").locator("h2")).not_to_have_text("Button")
        handle("detail.previous").press("ArrowLeft")
        expect(handle("detail.head").locator("h2")).to_have_text("Button")
        prelude, epilogue = script_frames()
        copied = {}
        for name, body in recipes.items():
            expected = prelude % ("grenat", "dark") + body + epilogue
            copied[name] = expected
        for _ in recipes:
            name = target("[data-control=\"detail.head\"] h2").inner_text().split()[0]
            assert target("[data-control=\"detail.snippet\"]").text_content() == copied.pop(name), name
            page.click("[data-control=\"detail.next\"]")
            expect(handle("detail.head").locator("h2")).not_to_have_text(name)
        assert not copied
        page.click("[data-control=\"detail.copy\"]")
        until(page, "v=>window.testCopy===v", arg=handle("detail.snippet").text_content())

        def get(selector, filename):
            with page.expect_download(timeout=10000) as event:
                target(selector).first.click()
            event.value.save_as(downloads / filename)
            return (downloads / filename).read_bytes()

        script = get("[data-control=\"detail.save\"]","main.luau")
        assert script.decode() == target("[data-control=\"detail.snippet\"]").text_content()
        page.keyboard.press("Escape")
        pack = get("[data-control=\"book.download\"]", "prisme.lvpk")
        assert hashlib.sha256(pack).hexdigest() in (APP/"louvre.lock").read_text(encoding="utf-8")
        prefix = "louvre new prisme-demo\ncd prisme-demo\n"
        online, offline = prefix + INSTALL, prefix + "louvre add prisme --path ../" + ARCHIVE
        for mode, command in (("github", online), ("prebuilt", prefix + PREBUILT), ("offline", offline)):
            if mode != "github":
                handle("source."+mode).click()
            expect(handle("source."+mode)).to_have_attribute("aria-pressed", "true")
            assert target("[data-control=\"install.commands\"]").text_content() == command
            page.click("[data-control=\"install.copy\"]")
            until(page, "v=>window.testCopy===v", arg=command)
        manual = get("[data-control=\"book.manual\"]", "Prisme.md").decode()
        assert manual == handbook(recipes, "grenat", "dark")
        assert 0 < manual.index(online) < manual.index(offline)
        page.click("[data-control=\"source.github\"]")
        expect(handle("install.commands")).to_have_text(online)
        pocket = (ROOT / "examples/pocket/src/main.luau").read_text(encoding="utf-8")
        themed = pocket.replace("P.theme()", 'P.theme{scheme="grenat",mode="dark"}')
        assert get("[data-control=\"book.pocket\"]", "pocket.luau").decode() == themed
        scripts = re.findall(r"\x60{3}luau\n(.*?)\n\x60{3}", manual, re.S)
        assert scripts == [(prelude % ("grenat", "dark") + body + epilogue).rstrip()
                           for body in recipes.values()]
        entry = get("[data-control=\"book.starter\"]","first.luau")
        assert entry.decode() == prelude % ("grenat","dark") + recipes["Stepper"] + epilogue
        expect(handle("pocket.open")).to_have_attribute("href", "https://linghechen.github.io/louvre-prisme/Pocket.html")
        expect(handle("studio.open")).to_have_attribute("href", "https://linghechen.github.io/louvre-prisme/Studio.html")
        expect(handle("book.source")).to_have_attribute("href", re.compile(r"/tree/main/examples/prisme/src/web$"))
        expect(handle("book.cli")).to_have_attribute("href", "https://github.com/LingHeChen/louvre-ui/releases/tag/v0.6.0")
        expect(handle("book.web")).to_have_attribute("href", "https://linghechen.github.io/louvre-ui/docs/reference/web/")
        expect(handle("lens")).to_have_attribute("role", "group")
        expect(handle("install.commands")).to_have_attribute("role", "group")
        handle("book.licenses").click()
        expect(page.locator("dialog[open]")).to_contain_text("Luau Web")
        expect(page.locator("dialog[open]")).to_contain_text("prisme 0.2.1")
        page.keyboard.press("Escape")
        expect(page.locator("dialog[open]")).to_have_count(0)
        expect(handle("book.licenses")).to_be_focused()
        expect(page.locator("#louvre-error")).to_have_count(0)
        assert not errors, errors
        mode = "offline" if local else "served"
        print(f"{engine.name} passed {mode}: {len(widths)} widths, grouped focus, clear, keyboard, deep links, incremental updates, mobile navigation, Git + release + offline install, {len(recipes)} sources, 5 downloads")
        if engine.name != "firefox":
            touch_test(browser, page_url, engine.name)
        replay_components(browser, page_url)
        if demos:
            replay_demos(browser, page_url)
        if cli:
            entries = dict(zip(recipes, scripts))
            entries["Pocket"] = themed
            verify_exports(browser, cli, downloads, entries)
    finally:
        browser.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("page", type=Path, nargs="?", default=ROOT / "dist/prisme/Prisme.html")
    parser.add_argument("--site-url", help="test a running site instead of a local HTML file")
    parser.add_argument("--browser", choices=["chromium","firefox","webkit"], action="append")
    parser.add_argument("--verify-demos", action="store_true", help="also replay sibling Pocket.html and Studio.html")
    parser.add_argument("--verify-exports", metavar="CLI", help="rebuild and run all entries from the downloaded handbook and package")
    args = parser.parse_args()
    cli = shutil.which(args.verify_exports) if args.verify_exports else None
    if args.verify_exports and not cli:
        parser.error("Louvre CLI not found")
    if args.site_url and not args.site_url.startswith(("http://", "https://")):
        parser.error("Expected an HTTP(S) site URL")
    examples = generate(False)
    with TemporaryDirectory(prefix="prisme-downloads-") as temp, sync_playwright() as browsers:
        for browser in args.browser or ["chromium"]:
            verify(getattr(browsers, browser), args.site_url or args.page.resolve().as_uri(), examples, Path(temp), Path(cli).resolve() if cli else None, args.verify_demos)
