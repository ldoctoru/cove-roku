// v1.23.0 performance: behaviour tests that run deployed component subs (the pure namespaces are in tests/brs/*.test.brs).
// Run on the build output: `npm run build` first (`npm test` does).
const test = require("node:test");
const assert = require("node:assert/strict");
const { runHarness } = require("./component-harness");

// D: a HomeSections route that is definitively missing is probed once per session
test("Home task: a 404 on HomeSections is remembered for the session, transient failures are not", async (t) => {
    const r = await runHarness(t, {
        stub: "home-sections-gate.brs",
        parts: [{ component: "components/tasks/HomeTask.brs", names: ["homeSections"] }],
    });
    assert.ok(r.checks >= 12, `checks run: ${r.checks}`);
});
