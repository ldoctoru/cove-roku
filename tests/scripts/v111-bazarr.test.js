const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness } = require("./component-harness");

const TASK = "components/tasks/BazarrTask.brs";
const FLOW = ["runOp", "opTest", "failed", "bazarrAuthViaBasicPage", "apiCall", "sendApi", "logCall", "secretsOf"];
const SECRETS = ["s3cret!", "bGl2aXU6czNjcmV0IQ==", "0123456789abcdef0123456789abcdef", "ffffffffffffffffffffffffffffffff"];

// (v1.11) Bazarr's sign-in: the page with Basic, the apiKey from it, X-API-KEY (and Basic) on /api, a refused key
// fetched again once, a page without a key or a 401 as "Bazarr login failed". The deployed task code with httpSend
// answered from fixtures (no network); no log line shows the password, the Basic value or a key.
test("bazarr: sign-in through the Basic page, key on /api, errors", async (t) => {
    const r = await runHarness(t, { component: TASK, names: FLOW, stub: "bazarr-task.brs" });
    assert.equal(r.cases, 8);
    assert.ok(r.checks >= 39, `checks run: ${r.checks}`);
    assert.match(r.stdout, /Cove: bazarr GET \/api\/system\/languages -> 200/);
    for (const s of SECRETS) assert.ok(!r.stdout.includes(s), `a log line shows ${s.slice(0, 4)}...`);
    t.diagnostic(`${r.checks} checks passed`);
});
