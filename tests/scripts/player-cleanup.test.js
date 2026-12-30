const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness } = require("./component-harness");

// The track list check at the first frame (PLAYER-026) and the pace of the subtitle sync lines (PLAYER-056)
test("player: no duplicate item request at the first frame, sync lines paced", async (t) => {
    const result = await runHarness(t, {
        component: "components/player/PlayerScreen.brs",
        names: ["requestInfo", "checkStreams", "onCueShown", "subSyncReport"],
        stub: "player-cleanup.brs",
        replace: [['createObject("roSGNode", "ApiTask")', "t_pc_task()"]],
    });
    assert.equal(result.cases, 2);
    t.diagnostic(`${result.checks} checks passed`);
});
