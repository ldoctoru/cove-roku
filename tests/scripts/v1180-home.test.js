const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness } = require("./component-harness");

test("Customize Home uses the deployed key handler and a disposable draft", async (t) => {
    const result = await runHarness(t, {
        component: "components/home/HomeEditor.brs",
        names: ["init", "openDraft", "editorEntry", "onKeyEvent", "refreshPreview", "drawEditor", "labelAt"],
        stub: "v1180-editor.brs",
    });
    assert.equal(result.cases, 2);
    assert.ok(result.checks >= 9);
});

test("position clearing is opt-in including a failed hide request", async (t) => {
    const result = await runHarness(t, {
        component: "components/home/HomeScreen.brs",
        names: ["unresumeStep", "onUnresume", "onClearChoice"],
        stub: "v1180-removal.brs",
        noHostObserve: true,
    });
    assert.equal(result.cases, 2);
});

test("Playback Info preserves each fact through docking and long values", async (t) => {
    const result = await runHarness(t, {
        component: "components/player/PlaybackInfoOverlay.brs",
        names: ["onLines", "addRowLabel"],
        stub: "v1180-info.brs",
    });
    assert.equal(result.cases, 1);
});
