const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness, runSceneHarness } = require("./component-harness");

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

test("recommendations and Similar use only permitted history and children", async (t) => {
    const result = await runHarness(t, {
        component: "components/tasks/HomeTask.brs",
        names: ["loadBecause", "firstIdOf"],
        stub: "v1180-discovery.brs",
    });
    assert.equal(result.cases, 2);
    assert.ok(result.checks >= 15);
});

test("Home picker respects known flags, row identity, folders and Upcoming", async (t) => {
    const result = await runSceneHarness(t, {
        main: "v1180-menu.brs",
        components: [
            {
                name: "MenuFixture", stub: "v1180-menu-screen.brs",
                iface: '<function name="choices" />',
                parts: [{ component: "components/home/HomeScreen.brs",
                    names: ["itemMenu", "isFolderKind", "isUpcomingCard", "clockText"] }],
            },
            {
                name: "Picker", stub: "labellist-stub.brs",
                iface: '<field id="options" type="array" /><field id="title" type="string" /><field id="purpose" type="string" /><field id="chosen" type="assocarray" /><field id="cancelled" type="boolean" />',
            },
        ],
    });
    assert.equal(result.cases, 1);
    assert.ok(result.checks >= 6);
});

test("credits speech explains Back once and Info yields without changing countdown", async (t) => {
    const result = await runHarness(t, {
        component: "components/player/PlayerScreen.brs",
        names: ["showCreditsCard", "onCountdown", "creditsCardKey", "placePlaybackInfo"],
        stub: "v1180-credits.brs",
    });
    assert.equal(result.cases, 1);
});
