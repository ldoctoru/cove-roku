// (Glass3D v2, review17 PR2) The G3* components: every component the gallery lists has its XML and .bs under
// src/components/g3/, every G3 XML is in the gallery, cards stay at 2 Poster layers at rest, the focused pill uses
// pillFocus (never the legacy fog pill), and the Diagnostics page (Settings → About → Diagnostics) has a Glass3D
// gallery entry (Up at the top of the list, OK) that opens the gallery over it; Back gives the focus back to the
// entry with the scroll kept (the deployed DiagnosticsScreen onKeyEvent / openG3Gallery / onG3GalleryClosed).
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const dir = path.join(root, "src/components/g3");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");

function galleryList() {
    const src = read("src/source/G3.bs");
    const m = src.match(/function galleryComponents\(\) as object\s*\n\s*return \[([^\]]*)\]/);
    assert.ok(m, "G3.galleryComponents returns a literal list");
    return [...m[1].matchAll(/"(G3\w+)"/g)].map((x) => x[1]);
}

test("every gallery component has its XML and .bs, named as the file", () => {
    const names = galleryList();
    assert.equal(names.length, 10);
    for (const n of [...names, "G3Gallery"]) {
        const xml = path.join(dir, n + ".xml");
        assert.ok(fs.existsSync(xml), `${n}.xml`);
        assert.ok(fs.existsSync(path.join(dir, n + ".bs")), `${n}.bs`);
        const x = fs.readFileSync(xml, "utf8");
        const base = n === "G3StillCard" ? "G3PosterCard" : "Group";
        assert.match(x, new RegExp(`<component name="${n}" extends="${base}">`), `${n} component name`);
        assert.match(x, new RegExp(`<script type="text/brightscript" uri="${n}.bs" />`), `${n} script`);
    }
});

test("the gallery lists every G3 component and draws each state", () => {
    const names = galleryList();
    const files = fs.readdirSync(dir).filter((f) => f.endsWith(".xml")).map((f) => f.slice(0, -4)).filter((n) => n !== "G3Gallery");
    assert.deepEqual([...files].sort(), [...names].sort(), "components/g3 XMLs = G3.galleryComponents()");
    const g = read("src/components/g3/G3Gallery.bs");
    assert.match(g, /G3\.galleryComponents\(\)/);
    assert.match(g, /G3\.galleryStates\(/);
    assert.match(read("src/components/g3/G3Gallery.xml"), /<field id="closed" type="boolean" alwaysNotify="true" \/>/);
});

test("cards: 2 Poster layers at rest, layer count noted, ring from Theme", () => {
    const x = read("src/components/g3/G3PosterCard.xml");
    const posters = x.match(/<Poster\b[^>]*>/g) || [];
    const atRest = posters.filter((p) => !/visible="false"/.test(p));
    assert.deepEqual(atRest.map((p) => /id="(\w+)"/.exec(p)[1]), ["art", "edge"], "art + edge at rest");
    assert.ok(posters.length <= 6, `${posters.length} Posters at most`);
    // (round 2) the edge carries the page-coloured r14 corners: one layer above art, placeholder and bar, below
    // the adornments, so all four corners round whatever is under them
    const body = x.match(/<Group id="body">([\s\S]*?)<\/Group>/)[1];
    const order = [...body.matchAll(/<(?:Poster|Rectangle|Label)\b[^>]*\bid="(\w+)"/g)].map((m) => m[1]);
    assert.deepEqual(order, ["ph", "art", "barTrack", "barFill", "edge", "ring", "check", "badgeBg", "badgeText", "focusRing"], "body order");
    assert.match(x, /Background assumption/, "the corners' page-colour assumption is documented");
    assert.match(x, /PR3[\s\S]{0,80}loadWidth \/ loadHeight/, "PR3 texture-load sizing noted");
    assert.match(x, /Poster layers: 2 at rest/, "layer count comment");
    // (G3StillCard is the same card at 400 x 225: it extends G3PosterCard and adds no layer)
    const still = read("src/components/g3/G3StillCard.xml");
    assert.doesNotMatch(still, /<Poster\b/);
    assert.match(still, /Poster layers: 2 at rest/);
    assert.match(read("src/components/g3/G3PosterCard.bs"), /Theme\.g3RingFrame\(/);
});

test("pill: pillFocus replaces the accent fill, no fog pill, zoom about the centre", () => {
    const bs = read("src/components/g3/G3Pill.bs");
    assert.match(bs, /G3\.pillPaint\(/);
    assert.match(bs, /scaleRotateCenter/);
    for (const f of fs.readdirSync(dir)) assert.doesNotMatch(fs.readFileSync(path.join(dir, f), "utf8"), /fogPill|g3_fog_pill/, f);
    assert.match(read("src/components/g3/G3Pill.xml"), /<field id="selected" type="boolean" alwaysNotify="true" \/>/);
});

test("diagnostics: the Glass3D gallery entry is on the Diagnostics page itself, Settings unchanged", () => {
    const xml = read("src/components/settings/DiagnosticsScreen.xml");
    // (round 2) hidden in the XML: only a sideloaded build (roAppInfo.IsDev(), initG3Entry) shows it
    assert.match(xml, /<Rectangle id="g3EntryBg"[^>]*visible="false"[^>]*\/>/);
    assert.match(xml, /<Label id="g3EntryLabel"[^>]*visible="false"[^>]*text="Glass3D gallery"/);
    // the production hint is the pre-PR2 one, byte for byte; the route is added at runtime on a sideload
    assert.match(xml, /<Label id="hint" translation="\[96,100\]" width="1400" height="36" vertAlign="center" color="0xFFFFFF9E" text="Up \/ Down scroll, Rewind \/ Fast Forward page, OK reads the log again, Back closes" \/>/);
    assert.doesNotMatch(xml.replace(/<!--[\s\S]*?-->/g, ""), /Up at the top: Glass3D gallery/, "no route in the production hint");
    const bs = read("src/components/settings/DiagnosticsScreen.bs");
    assert.match(bs, /^\s*initG3Entry\(\)$/m, "init sets the entry up");
    assert.match(read("src/source/G3.bs"), /createObject\("roAppInfo"\)\.IsDev\(\)/, "the switch is roAppInfo.IsDev()");
    // (the entry lives in Diagnostics: no Settings row, no Settings handler)
    for (const f of ["SettingsPages.bs", "SettingsScreen.bs"]) {
        assert.doesNotMatch(read(`src/components/settings/${f}`), /g3gallery|G3Gallery|Glass3D gallery/i, f);
    }
});

test("diagnostics: Up at the top + OK opens the gallery over Diagnostics; Back restores focus, entry and scroll", async (t) => {
    // (the observer can't fire in the interpreter: the stub calls onG3GalleryClosed; the wiring is checked here)
    const deployed = fs.readFileSync(path.join(root, "build/staging/components/settings/DiagnosticsScreen.brs"), "utf8");
    const open = deployed.match(/^sub openG3Gallery\(\)[\s\S]*?^end sub/m);
    assert.ok(open, "the deployed openG3Gallery");
    assert.match(open[0], /g\.observeField\("closed", "onG3GalleryClosed"\)/);
    assert.match(read("src/components/g3/G3Gallery.bs"), /else if key = "back"\n\s*m\.top\.closed = true/);
    const r = await runHarness(t, {
        noHostObserve: true,
        component: "components/settings/DiagnosticsScreen.brs",
        names: ["initG3Entry", "onKeyEvent", "setG3Entry", "openG3Gallery", "onG3GalleryClosed"],
        stub: "g3-gallery-nav.brs",
        nodes: ["components/g3/G3Gallery", "components/g3/G3Pill", "components/g3/G3Circle", "components/g3/G3Chip",
            "components/g3/G3Badge", "components/g3/G3Picker", "components/g3/G3PosterCard", "components/g3/G3StillCard",
            "components/g3/G3SegTabs", "components/g3/G3Toggle", "components/g3/G3SettingsRow"],
    });
    assert.equal(r.cases, 9);
    assert.ok(r.checks >= 150, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
