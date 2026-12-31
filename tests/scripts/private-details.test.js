const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness } = require("./component-harness");

test("a title's Playback Info shows the file path to administrators only, as About does", async (t) => {
    const r = await runHarness(t, {
        component: "components/details/DetailsScreen.brs", names: ["openPlaybackInfo", "applyAdmin"], stub: "playback-info-path.brs",
        replace: [['createObject("roSGNode", "TextPanel")', "t_panel()"]],
    });
    assert.equal(r.cases, 5);
    t.diagnostic(`${r.checks} checks passed`);
});

test("the discovery and Home log lines hold no server name or address", async (t) => {
    const r = await runHarness(t, {
        parts: [
            { component: "components/tasks/DiscoveryTask.brs", names: ["broadcastAndListen"] },
            { component: "components/tasks/HomeTask.brs", names: ["load"] },
        ],
        stub: "log-server-names.brs",
        replace: [
            ["Log_line(", "t_log("],
            ['createObject("roDatagramSocket")', "t_socket()"],
            ['createObject("roSocketAddress")', "t_address()"],
            ["wait(waitMs, port)", "t_event()"],
            ['type(msg) = "roSocketEvent"', "msg <> invalid"],
        ],
    });
    assert.equal(r.cases, 2);
    t.diagnostic(`${r.checks} checks passed`);
});
