const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness } = require("./component-harness");

// (v1.10.4 AP-3 / UX-9) Now Playing: each poll carries a generation; an answer older than the list on screen (a
// newer poll's answer or a live push) is dropped; a released page stops its poll.
test("now playing: a slow poll answer can't overwrite a newer list or a live push", async (t) => {
    const r = await runHarness(t, {
        component: "components/nowplaying/NowPlayingScreen.brs",
        names: ["refresh", "onSessions", "onLiveSessions", "onReleased"],
        stub: "nowplaying-poll.brs",
    });
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 24, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
