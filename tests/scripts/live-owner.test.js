const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness } = require("./component-harness");

test("LiveTask retires only its subscriptions and rejects superseded events", async t => {
    const result = await runHarness(t, {
        parts: [
            { component: "components/tasks/LiveTask.brs", names: ["work", "closeAsked", "onText"],
                optional: ["releaseLive", "observeLive"] },
            { component: "components/MainScene.brs", names: ["onLiveEvent"] },
        ],
        stub: "live-owner.brs",
    });
    assert.equal(result.cases, 2);
    t.diagnostic(result.checks + " checks passed");
});
