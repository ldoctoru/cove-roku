// (review19 PR2 round 1) The three reviewer fixes, each run on the deployed components (build/staging) through the
// component harness with real SceneGraph nodes:
// 1 UiCard: the resume ring clears the inset progress bar (rest and focus, every size) and the bar's dark keyline
//   stays visible at 100 % on bright art; the gallery has the combined focused / bright / 100 % / resume fixture.
// 2 UiPill, UiTab, UiSegTabs, UiSettingsRow: parent-owned focus and keys (focused field + callFunc("handleKey")).
// 3 UiRow: focusIndex reconciled to the built cards on shrink; an empty row never selects.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");
const noComments = (x) => x.replace(/<!--[\s\S]*?-->/g, "");
const ui = ["UiGallery", "UiPill", "UiTab", "UiSegTabs", "UiCard", "UiHero", "UiRow", "UiSettingsRow", "UiToggle", "UiTopBar", "UiAvatarMenu"]
    .map((n) => `components/ui/${n}`);

async function run(t, stub, cases, minChecks) {
    const r = await runHarness(t, { component: "components/ui/UiRow.brs", names: [], stub, nodes: ui });
    assert.equal(r.cases, cases);
    assert.ok(r.checks >= minChecks, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
}

test("fix 1: card ring clears the bar, keyline at 100 %, combined gallery fixture", async (t) => {
    await run(t, "ui-r1-card.brs", 4, 200);
});

test("fix 2: parent-owned focus and keys: behaviour, standalone and in the gallery", async (t) => {
    await run(t, "ui-r1-keys.brs", 7, 130);
});

test("fix 2: the parent-owned contract is declared and documented, one key path", () => {
    for (const n of ["UiPill", "UiTab", "UiSegTabs", "UiSettingsRow"]) {
        const xml = read(`src/components/ui/${n}.xml`);
        assert.match(noComments(xml), /<function name="handleKey" \/>/, `${n}: handleKey in the interface`);
        assert.match(xml, /Parent-owned focus and keys/, `${n}: the contract documented`);
        assert.doesNotMatch(read(`src/components/ui/${n}.bs`), /function onKeyEvent/, `${n}: no second (native) key path`);
        assert.match(read(`src/components/ui/${n}.bs`), /m\.top\.focusable = false/, `${n}: never takes the Roku focus`);
    }
});

test("fix 3: row focus reconciled to the built cards; empty never selects", async (t) => {
    await run(t, "ui-r1-row.brs", 6, 75);
});

test("fix 3: the row's key entry point is declared", () => {
    assert.match(noComments(read("src/components/ui/UiRow.xml")), /<function name="handleKey" \/>/);
});
