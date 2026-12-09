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
    assert.equal(r.cases, 17);
    assert.ok(r.checks >= 62, `checks run: ${r.checks}`);
    assert.match(r.stdout, /Cove: bazarr GET \/api\/system\/languages -> 200/);
    // (v1.11.1) a translate 404 logs Bazarr's reason, never the query (the subtitle's path)
    assert.match(r.stdout, /Cove: bazarr PATCH \/api\/subtitles -> 404: Subtitles file is not indexed by Bazarr/);
    assert.ok(!r.stdout.includes("a.en.srt&type="), "a log line shows the translate query");
    assert.match(r.stdout, /Cove: bazarr translate type=movie id=12 language=ro path=yes \(\.\.\.\/a\.en\.srt\) -> 404/);
    // (v1.11.2) an id past 2^31 keeps its digits in the debug line (was id=2147483647)
    assert.match(r.stdout, /Cove: bazarr translate type=episode id=101500006457 language=ro/);
    assert.ok(!r.stdout.includes("2147483647"), "an id clamped to INT32");
    for (const s of SECRETS) assert.ok(!r.stdout.includes(s), `a log line shows ${s.slice(0, 4)}...`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.11) The Subtitles (Bazarr) menu's steps: finding the title, Search and Download (language, results,
// download), notes for "Not found in Bazarr", "No subtitles found" and failures, and Back one step at a time
// (a request running is dropped, its late answer ignored). The deployed BazarrFlow code, panel and requests
// recorded by the stub.
const FLOW_UI = ["onStart", "onAnswer", "failBack", "chosenLangName", "onChosen", "askLangs", "onCancelled", "goBack", "finish", "textRows", "showBusy", "showNote", "showMenu", "showLangs", "showResults", "showSources", "showTargets", "isAttached", "pickerHasFocus"];
test("bazarr: the Subtitles (Bazarr) steps (search, download, translate) and Back", async (t) => {
    const r = await runHarness(t, { component: "components/bazarr/BazarrFlow.brs", names: FLOW_UI, stub: "bazarr-flow.brs" });
    assert.equal(r.cases, 9);
    assert.ok(r.checks >= 40, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.11) Entry points: the player's Subtitles menu row (only when Bazarr is set up), the flow opened in the
// panel's place (paused like every player panel), and on close: the player focused and playing again when the
// panel paused it, the item's streams read again after a change. The details page's ⋯ More opens it and
// focuses Play when it closes.
test("bazarr: the player's and the details page's entry points", async (t) => {
    const fs = require("node:fs");
    const path = require("node:path");
    const staging = path.resolve(__dirname, "../../build/staging");
    const r = await runHarness(t, {
        parts: [
            { component: "components/player/PlayerScreen.brs", names: ["onBazarrClosed", "resumeAfterPicker"] },
            { component: "components/player/SubtitlePanel.brs", names: ["onReady"] },
        ],
        stub: "bazarr-player.brs",
    });
    assert.equal(r.cases, 4);
    assert.ok(r.checks >= 18, `checks run: ${r.checks}`);
    const player = fs.readFileSync(path.join(staging, "components/player/PlayerScreen.brs"), "utf8");
    const open = player.match(/^sub openBazarr\(\)\n[\s\S]*?^end sub/m);
    assert.ok(open, "the deployed openBazarr");
    assert.match(open[0], /if m\.picker = invalid then\n\s+m\.pausedByPicker = m\.video\.state = "playing"/);
    assert.match(open[0], /m\.picker = f\n/);
    assert.match(open[0], /f\.setFocus\(true\)/);
    assert.match(player, /if c\.purpose = "subs" and c\.id = "bazarr"\n\s+openBazarr\(\)/);
    assert.match(player, /p\.bazarr = Bazarr_isConfigured\(\) and Bazarr_lookupOf\(m\.info\) <> invalid/);
    const details = fs.readFileSync(path.join(staging, "components/details/DetailsScreen.brs"), "utf8");
    assert.match(details, /else if id = "bazarr"\n\s+'[^\n]*\n\s+closeMenu\(\)\n\s+openBazarr\(\)/);
    const closed = details.match(/^sub onBazarrClosed\(ev as object\)\n[\s\S]*?^end sub/m);
    assert.ok(closed, "the deployed details onBazarrClosed");
    assert.match(closed[0], /closePicker\(\)\n\s+focusPlayButton\(\)/);
    assert.match(details, /bazarr: Bazarr_isConfigured\(\)/);
    assert.match(details, /bzFor <> "" and \(m\.item = invalid or bzFor <> Util_toText\(m\.item\.Id\)\)/);
    t.diagnostic(`${r.checks} checks passed`);
});
