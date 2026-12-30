const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness } = require("./component-harness");

// The error panel, pickers and closing window against title switches, transport commands and keys
test("player: panels and closing guard title switches, transport commands and keys", async (t) => {
    const result = await runHarness(t, {
        parts: [{
            component: "components/player/PlayerScreen.brs",
            names: ["handleTransport", "playNext", "playEpisode", "begin", "refreshPrefs", "resetState", "onKeyEvent",
                "close", "discardPending", "stopEncoding", "encodingsPath", "stopEncodingFor", "markIfWatched", "report", "cancelAudioCheck",
                "onState", "closePicker", "noteInput", "seekBy", "jumpTo", "instantReplay", "useAction", "resumeVideo", "clampSeek"],
            optional: ["transportUnderPanel", "nowPlayingFacts", "hideErrorPanel"],
        }],
        stub: "player-guards.brs",
    });
    assert.equal(result.cases, 15);
    t.diagnostic(`${result.checks} checks passed`);
});
