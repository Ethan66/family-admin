"""Smoke-test the built desktop UI without touching a real service or photo library."""
import os
import sys
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
from urllib.parse import urlsplit

from playwright.sync_api import sync_playwright


class StaticFiles(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def mock_backend(route):
    path = urlsplit(route.request.url).path
    data = {
        "/api/auth/login": {"accessToken": "test-session", "user": {
            "id": 1, "displayName": "自测", "role": "FAMILY_MEMBER", "familyId": 12}},
        "/api/dashboard": {"income": 1234, "expense": 12, "balance": 1222},
        "/api/transactions": {"records": [], "total": 0},
    }[path]
    route.fulfill(json={"data": data}, headers={"Access-Control-Allow-Origin": "*"})


def smoke(engine, url, options):
    browser = engine.launch(**options)
    layouts = {}
    try:
        for width, height in [(1440, 900), (960, 680)]:
            page = browser.new_page(viewport={"width": width, "height": height})
            page.set_default_timeout(8000)
            errors = []
            page.on("pageerror", lambda error: errors.append(str(error)))
            page.route("**/*", lambda route: route.continue_()
                       if route.request.url.startswith(url + "/") else mock_backend(route))
            page.add_init_script("""window.__TAURI_INTERNALS__ = {
              invoke: async (cmd) => {
                if (cmd === 'list_photo_root_json_files') return [];
                if (cmd !== 'load_resource_index') throw new Error(cmd);
                return {familyId:12, schemaVersion:2, resources:[], warnings:[], metadataById:{},
                  roots:{photos:['/home/test/照片'],movies:[],notes:[],exams:[]},
                  photoDirectories:['/home/test/照片/Trip','/home/test/照片/trip']};
              }
            }""")
            page.goto(url)
            button = page.locator(".login-button")
            button.wait_for()
            layouts[width] = {}
            def record_layout(selector):
                node = page.locator(selector).first
                node.wait_for()
                layouts[width][selector] = (
                    node.bounding_box(),
                    node.evaluate("el => getComputedStyle(el).backgroundColor"),
                )
            record_layout(".login-card")
            record_layout(".login-button")
            button.click()
            page.locator(".el-form-item__error").first.wait_for()
            box = button.bounding_box()
            assert box["x"] + box["width"] <= width and box["y"] + box["height"] <= height
            page.get_by_placeholder("请输入账号").fill("test")
            page.get_by_placeholder("请输入密码").fill("example")
            button.click()
            page.locator(".stat-value").filter(has_text="1,234").first.wait_for()
            record_layout(".sidebar")
            record_layout(".stat-grid")
            page.get_by_role("link", name="照片管理").click()
            page.locator(".photo-library-layout").wait_for()
            page.get_by_role("button", name="展开 照片").click()
            record_layout(".photo-directory-tree")
            record_layout(".photo-library-main")
            page.get_by_test_id("directory-/home/test/照片/Trip").click()
            assert page.locator(".photo-current-directory").inner_text() == "Trip"
            page.get_by_test_id("directory-/home/test/照片/trip").click()
            assert page.locator(".photo-current-directory").inner_text() == "trip"
            page.get_by_role("button", name="返回上一个文件夹").click()
            assert page.locator(".photo-current-directory").inner_text() == "Trip"
            page.reload()
            page.locator(".photo-library-layout").wait_for()
            page.locator(".logout-button").click()
            button.wait_for()
            assert not errors, errors
            print(engine.name, width, height, "PASS", flush=True)
            page.close()
    finally:
        browser.close()
    return layouts


def compare_layouts(webkit, chromium):
    for width, elements in webkit.items():
        for selector, (box, color) in elements.items():
            other, other_color = chromium[width][selector]
            delta = max(abs(box[key] - other[key]) for key in box)
            print(width, selector, "max delta (px)", round(delta, 2))
            assert color == other_color and delta <= 6, (selector, box, other, color, other_color)


if __name__ == "__main__":
    dist = Path(sys.argv[1]).resolve()
    assert (dist / "index.html").is_file()
    with ThreadingHTTPServer(("127.0.0.1", 0), partial(StaticFiles, directory=dist)) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as pw:
                url = f"http://127.0.0.1:{server.server_port}"
                webkit = smoke(pw.webkit, url, {})
                chromium = smoke(pw.chromium, url, {"executable_path": os.environ.get("CHROME_TEST")})
                compare_layouts(webkit, chromium)
        finally:
            server.shutdown()
