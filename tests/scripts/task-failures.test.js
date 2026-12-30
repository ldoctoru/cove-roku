// PLAYER-068: what PlayTask and ApiTask do with a refused, broken or missing answer. The deployed work subs and
// Api.execute run against a scripted server (scripted-transfer.js). Test ids: docs/player-audit/12_TEST_PLAN.md.
const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness } = require("./component-harness");
const { scriptedTransfer } = require("./scripted-transfer");

const HTML = "<html><body>502 Bad Gateway</body></html>";
const BODIES = { empty: "", truncated: '{"MediaSources":[', html: HTML, bare: '"ok"', nosources: '{"MediaSources":[]}' };

// The answer is named in the url: "http503", "body-html" (200 with that body), "offline" or "silent"
function server(url) {
    const status = /http(\d{3})/.exec(url);
    if (status) return { code: Number(status[1]), body: HTML };
    const body = /body-(\w+)/.exec(url);
    if (body) return { code: 200, body: BODIES[body[1]] };
    if (url.includes("offline")) return { code: -7, reason: "Failed to connect" };
    return null;
}

const playTask = (t, stub) => runHarness(t, {
    component: "components/tasks/PlayTask.brs", names: ["work"], stub,
    // (its 30 s wait for the server, shortened, and the flush counted)
    replace: [["timeout: 30000", "timeout: 30"], ["Log_flush()", "t_flush()"]],
});

test("PlayTask: PLAYER-T-006, -070..-074, -076, -077 a failed or broken PlaybackInfo ends in a readable error", async (t) => {
    const asked = scriptedTransfer(t, server);
    const r = await playTask(t, "play-failures.brs");
    assert.equal(r.cases, 12);
    // (one request per start; a 401 once more with the old Emby headers while the server's sign-in form is unknown)
    const starts = asked.map((a) => /Items\/([\w-]+)\/PlaybackInfo/.exec(a.url)[1]);
    assert.deepEqual(starts, ["http401", "http401", "http404", "http429", "http500", "http503", "body-empty", "http401",
        "body-truncated", "body-html", "body-bare", "body-nosources", "silent", "offline"]);
    assert.ok(asked.every((a) => a.method === "POST"));
    assert.ok(!r.stdout.includes("t0ken"), "no token in the log");
});

// PLAYER-T-006 also expects the batched log lines to be sent. The error paths of work() return before Log.flush(), so
// they aren't: a behaviour change, left to its own fix (PLAYER-068). Remove "todo" with it.
test("PlayTask: PLAYER-T-006 the log is flushed after a failed start", { todo: "PLAYER-068: work() returns before Log.flush() on errors" }, async (t) => {
    scriptedTransfer(t, server);
    await playTask(t, "play-failures-flush.brs");
});

test("ApiTask: PLAYER-T-071, -072, -075, -076, -077 failed requests are always answered, and never repeated tightly", async (t) => {
    const asked = scriptedTransfer(t, server);
    const r = await runHarness(t, {
        component: "components/tasks/ApiTask.brs", names: ["work", "resendReport", "timedExecute", "readCached", "saveCached"],
        stub: "api-failures.brs",
        // (the waits between two tries are recorded, not slept)
        replace: [["sleep(ms)", "t_wait(ms)"]],
    });
    assert.equal(r.cases, 6);
    assert.deepEqual(asked.map((a) => `${a.method} ${a.url.replace("http://nas:8096/", "").replace(/\?.*/, "")}`), [
        "POST silent/Progress",
        "POST offline/Progress", "POST offline/Progress", "POST offline/Progress",
        "POST http429/Progress", "POST http429/Progress", "POST http429/Progress", "GET http429/Items",
        "POST http404/PlayedItems", "POST body-empty/UserPlayedItems",
        "POST http404/PlayedItems", "POST http404/UserPlayedItems",
        "POST http500/PlayedItems",
        "GET body-empty", "GET body-truncated", "GET body-html", "GET body-bare",
    ]);
    assert.ok(!r.stdout.includes("t0ken"), "no token in the log");
});
