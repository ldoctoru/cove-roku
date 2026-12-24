// v1.22.0 hardening: behaviour tests for the fixes that run deployed component subs (the pure-namespace ones are in
// tests/brs/*.test.brs). Run on the build output: `npm run build` first (`npm test` does).
const test = require("node:test");
const assert = require("node:assert/strict");
const { runHarness, runSceneHarness } = require("./component-harness");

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

// B1: both Recently Added requests of the Home task go through HomeLayout.recentPaths (no unfiltered Latest left)
test("Home task: every Recently Added request is the type-filtered one", () => {
    const fs = require("node:fs");
    const path = require("node:path");
    const task = fs.readFileSync(path.resolve(__dirname, "../../build/staging/components/tasks/HomeTask.brs"), "utf8");
    const rows = task.match(/"Recently Added"/g) || [];
    assert.equal(rows.length, 2, "the two Recently Added rows");
    assert.equal((task.match(/HomeLayout_recentPaths\(/g) || []).length, 2, "both ask recentPaths");
    assert.equal((task.match(/Items\/Latest\?Limit=20/g) || []).length, 0, "no unfiltered Latest request for them");
});

// D1 + R1: deep links on MainScene's deployed subs (the ResumeTestScene stand-in pages and requests)
test("Deep links: the latest accepted link wins; series ratings are kept only for the scope that asked", async (t) => {
    const r = await runSceneHarness(t, {
        main: "deeplink-order.brs",
        nodes: ["components/profiles/PinFlow"],
        components: [{
            name: "ResumeTestScene", extends: "Scene", stub: "resume-scene.brs",
            iface: '<field id="deepLink" type="assocarray" alwaysNotify="true" onChange="onDeepLink" />'
                + '<function name="setup" /><function name="nodes" /><function name="openDialog" />'
                + '<function name="suspend" /><function name="resume" /><function name="back" /><function name="probe" />'
                + '<function name="playKey" /><function name="openSeason" /><function name="answer" /><function name="askPinFor" />'
                + '<function name="pinTimer" /><function name="pinQueued" />'
                + '<function name="useServer" /><function name="setToken" /><function name="cachedSeries" />',
            parts: [{
                component: "components/MainScene.brs",
                names: ["focusTopBar", "barCurrent", "customSuspend", "customResume", "pop", "restoreCaller", "barTopIsTab", "stopPlayers", "dropTop",
                    "top", "topIs", "closeDialog", "endLockPass", "stopNextAsk", "nowSecs",
                    "playFromCard", "quickCurrent", "quickFailed", "onQuickItem", "quickRated", "quickStart", "onQuickList", "dispatchResponse",
                    "openItem", "nextReqId", "isTopScreen", "onDeepLink", "openDeepLink", "onDeepLinkItem", "holdLink", "askPin", "onPinResult", "runAct"],
                optional: ["resumeHome", "settingsClosed", "retireForHome", "homeIsBase", "releasePicBuffers", "setPicGate"],
            }],
        }],
    });
    assert.equal(r.cases, 10);
    assert.ok(r.checks >= 30, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
