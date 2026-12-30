const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness } = require("./component-harness");

// The deployed player's seek targets (PLAYER-017, 023, 025) and pause while buffering (PLAYER-016); the player
// around the extracted subs is stubbed in tests/brs/player-seek-clamp.brs.
test("player: seek targets stay inside the video, voice seek adds to a pending jump, pause while buffering", async (t) => {
    const result = await runHarness(t, {
        stub: "player-seek-clamp.brs",
        parts: [{
            component: "components/player/PlayerScreen.brs",
            names: ["seekBy", "jumpTo", "seekToChapter", "jumpChapter", "applySeek", "currentPos", "togglePause",
                "handleTransport", "onState"],
            optional: ["clampSeek"],
        }],
    });
    assert.equal(result.cases, 7);
    t.diagnostic(`${result.checks} checks passed`);
});
