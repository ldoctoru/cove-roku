const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness, runSceneHarness } = require("./component-harness");

const PLAYER = "components/player/PlayerScreen.brs";

// Playback reports (Start / Progress / Stopped): which go out, at which position, and how often
test("player: Stopped on every session switch, its position and its Failed flag", async (t) => {
    const result = await runHarness(t, {
        component: PLAYER,
        names: ["report", "playEpisode", "restartAt", "reportFailedStop", "noteJump", "close"],
        stub: "player-reporting.brs",
    });
    assert.equal(result.cases, 6);
    t.diagnostic(`${result.checks} checks passed`);
});

test("ApiTask: an undelivered report is sent again at most twice", async (t) => {
    const result = await runHarness(t, {
        parts: [{ component: "components/tasks/ApiTask.brs", names: ["work"], optional: ["resendReport"] }],
        stub: "report-task.brs",
    });
    assert.equal(result.cases, 5);
});

test("player: a newer report drops the retries of the older ones", async (t) => {
    const result = await runSceneHarness(t, {
        main: "report-fire.brs",
        components: [
            { name: "ApiTask", extends: "Node", stub: "empty.brs", iface: '<field id="request" type="assocarray" /><field id="discard" type="boolean" value="false" /><field id="control" type="string" /><field id="state" type="string" />' },
            { name: "ReportPage", stub: "report-fire-page.brs", iface: '<field id="server" type="assocarray" /><function name="send" />', children: '<Group id="tasks" />', parts: [{ component: PLAYER, names: ["fire", "tasksHolder"], optional: ["dropOldReports"] }] },
            { name: "ReportScene", extends: "Scene", stub: "empty.brs", children: '<ReportPage id="page" />' },
        ],
    });
    assert.equal(result.cases, 1);
});
