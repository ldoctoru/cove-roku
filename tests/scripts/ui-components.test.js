// (review19 PR2) The monochrome Ui* components: every component the gallery lists has its XML and .bs under
// src/components/ui/, every Ui XML is in the gallery, the card stays at 2 Poster layers at rest (layer count noted),
// green appears only on the card's ring / badge / check, and the Diagnostics page (Settings → About → Diagnostics)
// has a sideload-only "Monochrome UI gallery" entry (Up at the top of the list, Up again, OK) that opens the gallery
// over it; Back gives the focus back to the entry with the scroll kept.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const dir = path.join(root, "src/components/ui");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");
const noComments = (x) => x.replace(/<!--[\s\S]*?-->/g, "");

function galleryList() {
    const src = read("src/source/UiKit.bs");
    const m = src.match(/function galleryComponents\(\) as object\s*\n\s*return \[([^\]]*)\]/);
    assert.ok(m, "UiKit.galleryComponents returns a literal list");
    return [...m[1].matchAll(/"(Ui\w+)"/g)].map((x) => x[1]);
}

test("every gallery component has its XML and .bs, named as the file", () => {
    const names = galleryList();
    assert.equal(names.length, 10);
    for (const n of [...names, "UiGallery"]) {
        const xml = path.join(dir, n + ".xml");
        assert.ok(fs.existsSync(xml), `${n}.xml`);
        assert.ok(fs.existsSync(path.join(dir, n + ".bs")), `${n}.bs`);
        const x = fs.readFileSync(xml, "utf8");
        assert.match(x, new RegExp(`<component name="${n}" extends="Group">`), `${n} component name`);
        assert.match(x, new RegExp(`<script type="text/brightscript" uri="${n}.bs" />`), `${n} script`);
    }
});

test("every Ui XML is in the gallery, and every .bs has its XML", () => {
    const names = galleryList();
    const files = fs.readdirSync(dir);
    const xmls = files.filter((f) => f.endsWith(".xml")).map((f) => f.slice(0, -4));
    const bss = files.filter((f) => f.endsWith(".bs")).map((f) => f.slice(0, -3));
    assert.deepEqual([...bss].sort(), [...xmls].sort(), "one .bs per XML");
    assert.deepEqual(xmls.filter((n) => n !== "UiGallery").sort(), [...names].sort(), "components/ui XMLs = UiKit.galleryComponents()");
    for (const f of files) assert.match(f, /^Ui\w+\.(xml|bs)$/, `${f}: Ui prefix`);
    const g = read("src/components/ui/UiGallery.bs");
    assert.match(g, /UiKit\.galleryComponents\(\)/);
    assert.match(g, /UiKit\.galleryStates\(/);
    assert.match(g, /else if key = "back"\n\s*m\.top\.closed = true/);
    assert.match(read("src/components/ui/UiGallery.xml"), /<field id="closed" type="boolean" alwaysNotify="true" \/>/);
    assert.match(read("src/components/ui/UiGallery.xml"), /text="Monochrome UI gallery"/);
});

test("card: 2 Poster layers at rest, 10 at most (9 + the On Picture scrim), layer count noted", () => {
    const x = read("src/components/ui/UiCard.xml");
    const posters = noComments(x).match(/<Poster\b[^>]*>/g) || [];
    const atRest = posters.filter((p) => !/visible="false"/.test(p));
    assert.deepEqual(atRest.map((p) => /id="(\w+)"/.exec(p)[1]), ["art", "mask"], "art + corner mask at rest");
    // (review19 PR4) +1: the scrim under the caption on the art (Home's Card Text On Picture)
    assert.ok(posters.length <= 10, `${posters.length} Posters at most`);
    assert.match(x, /Poster layers: 2 at rest/, "layer count comment");
    const body = noComments(x).match(/<Group id="body">([\s\S]*?)<\/Group>/)[1];
    const order = [...body.matchAll(/<(?:Poster|Rectangle|Label)\b[^>]*\bid="(\w+)"/g)].map((m) => m[1]);
    assert.deepEqual(order, ["shadow", "ph", "art", "scrim", "mask", "track", "fill", "badgeBg", "badgeText", "check", "ring", "outline"], "body order");
    assert.match(read("src/components/ui/UiCard.bs"), /Theme\.monoRingFrame\(/);
    assert.match(read("src/components/ui/UiCard.bs"), /UiKit\.cardRect\(/);
});

test("green only on the card's ring, badge and check; labels never scale", () => {
    for (const f of fs.readdirSync(dir)) {
        const src = fs.readFileSync(path.join(dir, f), "utf8");
        assert.doesNotMatch(src, /52B54B|30D158|\.accent\b(?!\.)/i, `${f}: no green literal or accent token`);
        if (f !== "UiCard.bs") assert.doesNotMatch(src, /accent\.(ring|badge|check)/, `${f}: accent only on the card`);
        assert.doesNotMatch(noComments(src), /\.scale\s*=|scale="/, `${f}: nothing scales (whole-pixel rule)`);
    }
    const ui = read("src/source/UiKit.bs");
    assert.doesNotMatch(ui, /52B54B|accent/i, "UiKit.bs: no accent at all");
});

test("diagnostics: the Monochrome UI gallery entry, hidden in the XML; production unchanged", () => {
    const xml = read("src/components/settings/DiagnosticsScreen.xml");
    assert.match(xml, /<Rectangle id="uiEntryBg"[^>]*visible="false"[^>]*\/>/);
    assert.match(xml, /<Label id="uiEntryLabel"[^>]*visible="false"[^>]*text="Monochrome UI gallery"/);
    assert.match(xml, /<Label id="where" translation="\[1324,52\]"/, "the row count stays where it was in the XML");
    const bs = read("src/components/settings/DiagnosticsScreen.bs");
    assert.match(bs, /^\s*initUiEntry\(\)$/m, "init sets the entry up");
    assert.match(read("src/source/UiKit.bs"), /createObject\("roAppInfo"\)\.IsDev\(\)/, "the switch is roAppInfo.IsDev()");
    for (const f of ["SettingsPages.bs", "SettingsScreen.bs"]) {
        assert.doesNotMatch(read(`src/components/settings/${f}`), /UiGallery|Monochrome UI gallery/i, f);
    }
    const deployed = fs.readFileSync(path.join(root, "build/staging/components/settings/DiagnosticsScreen.brs"), "utf8");
    const open = deployed.match(/^sub openUiGallery\(\)[\s\S]*?^end sub/m);
    assert.ok(open, "the deployed openUiGallery");
    assert.match(open[0], /g\.observeField\("closed", "onUiGalleryClosed"\)/);
});

test("diagnostics: Up, Up + OK opens the gallery; Back restores focus, entry and scroll; every state renders", async (t) => {
    const ui = ["UiGallery", ...galleryList()].map((n) => `components/ui/${n}`);
    const r = await runHarness(t, {
        noHostObserve: true,
        component: "components/settings/DiagnosticsScreen.brs",
        names: ["initG3Entry", "initUiEntry", "onKeyEvent", "setG3Entry", "setUiEntry", "openG3Gallery", "onG3GalleryClosed",
            "openUiGallery", "onUiGalleryClosed"],
        stub: "ui-gallery-nav.brs",
        nodes: ui,
    });
    assert.equal(r.cases, 10);
    assert.ok(r.checks >= 150, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
