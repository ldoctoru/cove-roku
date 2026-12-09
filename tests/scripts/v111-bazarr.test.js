const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness } = require("./component-harness");

const TASK = "components/tasks/BazarrTask.brs";
const FLOW = ["runOp", "opTest", "opMatch", "notFound", "pagedCandidates", "opLangs", "opSearch", "opDownload", "opTranslate", "failed", "bazarrAuthViaBasicPage", "apiCall", "sendApi", "logCall", "secretsOf"];
const SECRETS = ["s3cret!", "bGl2aXU6czNjcmV0IQ==", "0123456789abcdef0123456789abcdef", "ffffffffffffffffffffffffffffffff"];

// (v1.11) Bazarr's sign-in: the page with Basic, the apiKey from it, X-API-KEY (and Basic) on /api, a refused key
// fetched again once, a page without a key or a 401 as "Bazarr login failed". The deployed task code with httpSend
// answered from fixtures (no network); no log line shows the password, the Basic value or a key.
test("bazarr: sign-in through the Basic page, key on /api, errors; paged match; search, download and translate requests", async (t) => {
    const r = await runHarness(t, { component: TASK, names: FLOW, stub: "bazarr-task.brs" });
    assert.equal(r.cases, 15);
    assert.ok(r.checks >= 62, `checks run: ${r.checks}`);
    assert.match(r.stdout, /Cove: bazarr GET \/api\/system\/languages -> 200/);
    for (const s of SECRETS) assert.ok(!r.stdout.includes(s), `a log line shows ${s.slice(0, 4)}...`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.11) The Subtitles (Bazarr) menu's steps: finding the title, Search and Download (language, results,
// download), notes for "Not found in Bazarr", "No subtitles found" and failures, and Back one step at a time
// (a request running is dropped, its late answer ignored). The deployed BazarrFlow code, panel and requests
// recorded by the stub.
const FLOW_UI = ["onStart", "onAnswer", "failBack", "chosenLangName", "onChosen", "askLangs", "onCancelled", "goBack", "finish", "textRows", "showBusy", "showNote", "showMenu", "showLangs", "showResults", "showSources", "showTargets"];
test("bazarr: the Subtitles (Bazarr) steps (search, download, translate) and Back", async (t) => {
    const r = await runHarness(t, { component: "components/bazarr/BazarrFlow.brs", names: FLOW_UI, stub: "bazarr-flow.brs" });
    assert.equal(r.cases, 7);
    assert.ok(r.checks >= 40, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
