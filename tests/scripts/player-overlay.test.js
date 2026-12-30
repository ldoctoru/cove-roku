const assert = require("node:assert/strict");
const test = require("node:test");
const { runSceneHarness } = require("./component-harness");

// The Playback Info panel's refresh (PLAYER-042) and the player's cached settings and display facts (PLAYER-046)
test("player: Playback Info reuses its rows and rests while hidden; settings and display facts cached", async (t) => {
    const result = await runSceneHarness(t, {
        main: "player-overlay.brs",
        nodes: ["components/player/PlaybackInfoOverlay"],
        components: [{
            name: "OverlayFixture",
            stub: "player-overlay-page.brs",
            iface: '<function name="panel" /><function name="prefs" /><function name="caps" />',
            parts: [{
                component: "components/player/PlayerScreen.brs",
                names: ["togglePlaybackInfo", "placePlaybackInfo", "refreshPlaybackInfo", "refreshPrefs", "playerCaps"],
            }],
        }],
    });
    assert.equal(result.cases, 5);
    t.diagnostic(`${result.checks} checks passed`);
});
