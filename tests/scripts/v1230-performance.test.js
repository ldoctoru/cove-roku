// v1.23.0 performance: behaviour tests that run deployed component subs (the pure namespaces are in tests/brs/*.test.brs).
// Run on the build output: `npm run build` first (`npm test` does).
const test = require("node:test");
const assert = require("node:assert/strict");
const { runHarness, runSceneHarness } = require("./component-harness");

// D: a HomeSections route that is definitively missing is probed once per session
test("Home task: a 404 on HomeSections is remembered for the session, transient failures are not", async (t) => {
    const r = await runHarness(t, {
        stub: "home-sections-gate.brs",
        parts: [{ component: "components/tasks/HomeTask.brs", names: ["homeSections"] }],
    });
    assert.ok(r.checks >= 12, `checks run: ${r.checks}`);
});

// A: the pool of hidden Posters that carries out the picture buffer's decisions (the real component)
test("Picture buffer pool: exact load size, few loads at once, release, gate, failures, no uri in the log", async (t) => {
    const r = await runSceneHarness(t, {
        main: "picpool.brs",
        timerStub: true,
        nodes: ["components/common/PicPool"],
        components: [{
            name: "PicGateHelper", stub: "picpool-gate.brs",
            iface: '<function name="setGate" /><function name="armFail" /><function name="failCount" />',
        }],
    });
    assert.ok(r.checks >= 30, `checks run: ${r.checks}`);
    const lines = r.stdout.split("\n");
    const after = (mark) => {
        const at = lines.findIndex((l) => l.trim() === "MARK " + mark);
        assert.ok(at >= 0, "marker " + mark);
        return lines.slice(at + 1).find((l) => l.startsWith("Cove: pictures"));
    };
    assert.match(after("reuse"), /^Cove: pictures test ahead 1 reused 1 dropped 0 est \d+ KB \(test end\)$/, "only the finished load is a reuse");
    assert.match(after("line"), /^Cove: pictures test ahead 1 reused 0 dropped 1 est \d+ KB \(page hidden\)$/);
    for (const l of lines.filter((s) => s.startsWith("Cove: pictures"))) assert.ok(!l.includes("http"), "no uri in: " + l);
});

// A: MainScene's gate: the memory level holds the buffers off, and a new profile or server, playback and suspend release them
test("Picture buffer gate: memory level and releases from MainScene", async (t) => {
    const r = await runHarness(t, {
        stub: "picgate.brs",
        parts: [{ component: "components/MainScene.brs", names: ["onMemEvent", "reset"], optional: ["releasePicBuffers", "setPicGate", "followMemoryLevel"] }],
    });
    assert.ok(r.checks >= 12, `checks run: ${r.checks}`);
});

test("Picture buffer gate: playback and suspend release the buffers", () => {
    const fs = require("node:fs");
    const path = require("node:path");
    const scene = fs.readFileSync(path.resolve(__dirname, "../../build/staging/components/MainScene.brs"), "utf8");
    const body = (name) => scene.match(new RegExp(`^(sub|function) ${name}\\(.*?^end \\1`, "ms"))[0];
    assert.match(body("openPlayer"), /releasePicBuffers\("playback"\)/, "playback starts");
    assert.match(body("customSuspend"), /releasePicBuffers\("suspend"\)/, "the app is suspended");
});

// D: the session's HomeSections memory is a global MainScene declares, so HomeTask (a Task thread) only writes it
test("HomeSections memory: MainScene declares the global the Home task writes", () => {
    const fs = require("node:fs");
    const path = require("node:path");
    const scene = fs.readFileSync(path.resolve(__dirname, "../../build/staging/components/MainScene.brs"), "utf8");
    const init = scene.match(/^sub init\(.*?^end sub/ms)[0];
    assert.match(init, /homeSectionsGone:\s*""/, "declared empty at start");
});

// A: the glue on the five pages: the touch, the plan at the cards' own size, nothing while hidden, closed or elsewhere
for (const [name, stub, comp] of [["Library", "picscreen-grid.brs", "library/LibraryScreen"], ["See All", "picscreen-seeall.brs", "seeall/SeeAllScreen"]]) {
    test(`${name}: the picture buffer follows the grid's focus`, async (t) => {
        const r = await runHarness(t, {
            stub,
            parts: [{ component: `components/${comp}.brs`, names: ["touchPicBuffer", "onPicDue", "onPicVisible", "onPicReleased"] }],
        });
        assert.ok(r.checks >= 22, `checks run: ${r.checks}`);
    });
}

test("Home: the picture buffer follows the rows' focus", async (t) => {
    const r = await runHarness(t, {
        stub: "picscreen-home.brs",
        parts: [{ component: "components/home/HomeScreen.brs", names: ["touchPicBuffer", "onPicDue", "onPicVisible", "onPicReleased"] }],
    });
    assert.ok(r.checks >= 12, `checks run: ${r.checks}`);
});

test("Search: the picture buffer follows the results' focus", async (t) => {
    const r = await runHarness(t, {
        stub: "picscreen-search.brs",
        parts: [{ component: "components/search/SearchScreen.brs", names: ["onPicFocused", "rememberPicWindow", "onPicDue", "onPicVisible"] }],
    });
    assert.ok(r.checks >= 10, `checks run: ${r.checks}`);
});

test("Favorites: the picture buffer follows the grid's focus", async (t) => {
    const r = await runHarness(t, {
        stub: "picscreen-favorites.brs",
        parts: [{ component: "components/favorites/FavoritesScreen.brs", names: ["onPicFocused", "onPicDue", "onPicVisible", "onPicReleased"] }],
    });
    assert.ok(r.checks >= 20, `checks run: ${r.checks}`);
});

// every page that has a pool lets go of it when it closes, and builds it in its own children
test("Picture buffer: every page has its pool and releases it when it closes", () => {
    const fs = require("node:fs");
    const path = require("node:path");
    const staging = path.resolve(__dirname, "../../build/staging/components");
    for (const [dir, file] of [["home", "HomeScreen"], ["library", "LibraryScreen"], ["seeall", "SeeAllScreen"], ["favorites", "FavoritesScreen"], ["search", "SearchScreen"]]) {
        const xml = fs.readFileSync(path.join(staging, dir, file + ".xml"), "utf8");
        const code = fs.readFileSync(path.join(staging, dir, file + ".brs"), "utf8");
        assert.match(xml, /<PicPool id="picPool"/, `${file} has a pool`);
        assert.match(code, /"page closed"/, `${file} releases it when closed`);
        assert.match(code, /observeFieldScoped\("released", "onPicReleased"\)/, `${file} hears that it closed`);
        assert.match(code, /"page hidden"/, `${file} releases it when hidden`);
    }
});
