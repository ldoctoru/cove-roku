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
        nodes: ["components/ui/PicPool"],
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
