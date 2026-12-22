// v1.22.0 hardening: behaviour tests for the fixes that run deployed component subs (the pure-namespace ones are in
// tests/brs/*.test.brs). Run on the build output: `npm run build` first (`npm test` does).
const test = require("node:test");
const assert = require("node:assert/strict");
const { runHarness } = require("./component-harness");

// A1: See All's backdrop follows the focus: A -> B -> A, and a B picture still loading
test("See All backdrop: A -> B -> A cancels B's timer and rejects its late completion", async (t) => {
    const r = await runHarness(t, {
        stub: "seeall-backdrop.brs",
        noHostObserve: true,
        parts: [{
            component: "components/seeall/SeeAllScreen.brs",
            names: ["queueBackdrop", "onBackdropTimer", "onBackdropLoaded"],
            optional: ["cancelBackdropLoad"],
        }],
    });
    assert.ok(r.checks >= 10, `checks run: ${r.checks}`);
});

// W1: a failed "Ask who's watching" save shows the existing failure notice and redraws from storage
test("Settings: a failed Who's watching save shows the failure notice and redraws from storage", async (t) => {
    const r = await runHarness(t, {
        stub: "settings-ask-who.brs",
        noHostObserve: true,
        parts: [{ component: "components/settings/SettingsScreen.brs", names: ["runAct"] }],
    });
    assert.ok(r.checks >= 9, `checks run: ${r.checks}`);
});
