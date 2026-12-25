// node --test tests/scripts
// The look goes through the tokens in src/source/Theme.bs: a colour or a Roku system font typed anywhere else makes
// a screen drift from the rest. This ratchet fails when either count grows; a lower count must be recorded here, so
// it can't grow back.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs"), path = require("node:path"), os = require("node:os");
const { runSceneHarness } = require("./component-harness");

const SRC = path.join(__dirname, "..", "..", "src");
const COLOUR = /(?:\b0x|#)(?:[0-9a-f]{8}|[0-9a-f]{6})\b/gi;
const SYSTEM_FONT = /\bfont:\w+/gi;

// What may stay, and why. Anything not listed is 0.
const ALLOWED = {
    // the tokens themselves: mono, the opt-in Navy theme, the Background choices, Roku's dialog palette
    "source/Theme.bs": { colours: 94, fonts: 0 },
    // the viewer's subtitle style: Roku's caption colours, shadow and background, in the captions' own font
    "source/Subs.bs": { colours: 12, fonts: 1 },
    // the Subtitles preview shows that same font
    "components/settings/SettingsScreen.bs": { colours: 0, fonts: 1 },
    // Roku reads the splash colour from the manifest, before any code runs
    manifest: { colours: 1, fonts: 0 },
};

function walk(dir) {
    return fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
        const p = path.join(dir, e.name);
        return e.isDirectory() ? walk(p) : [p];
    });
}

// Code without its comment lines (.bs / .brs) or comments (.xml)
function code(file) {
    const text = fs.readFileSync(file, "utf8");
    if (file.endsWith(".xml")) return text.replace(/<!--[\s\S]*?-->/g, "");
    return text.split("\n").filter((l) => !/^\s*('|rem\s)/i.test(l)).join("\n");
}

function counts(dir) {
    const out = {};
    for (const file of walk(dir)) {
        const rel = path.relative(dir, file).split(path.sep).join("/");
        if (!/\.(bs|brs|xml)$/i.test(rel) && rel !== "manifest") continue;
        const text = code(file);
        const n = { colours: (text.match(COLOUR) || []).length, fonts: (text.match(SYSTEM_FONT) || []).length };
        if (n.colours || n.fonts) out[rel] = n;
    }
    return out;
}

function grown(found, allowed) {
    return Object.keys(found).flatMap((f) => ["colours", "fonts"]
        .filter((k) => found[f][k] > (allowed[f]?.[k] ?? 0))
        .map((k) => `${f}: ${found[f][k]} typed ${k}, ${allowed[f]?.[k] ?? 0} allowed (use Theme.bs)`));
}

test("the ratchet itself: a new typed colour or system font fails, comments don't count", () => {
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "cove-look-"));
    try {
        fs.writeFileSync(path.join(tmp, "a.bs"), `' white is 0xFFFFFFFF\nx.color = "0xFFFFFFFF"\nf.uri = "font:BoldSystemFontFile"\n`);
        fs.writeFileSync(path.join(tmp, "b.xml"), `<!-- color="0x000000FF" -->\n<Label color="#112233" />\n<Font uri="font:MediumSystemFontFile" />\n`);
        fs.writeFileSync(path.join(tmp, "clean.xml"), `<Font uri="pkg:/fonts/Inter-Bold.ttf" />\n`);
        const found = counts(tmp);
        assert.deepEqual(found, { "a.bs": { colours: 1, fonts: 1 }, "b.xml": { colours: 1, fonts: 1 } });
        assert.equal(grown(found, {}).length, 4);
        assert.equal(grown(found, { "a.bs": { colours: 1, fonts: 1 }, "b.xml": { colours: 0, fonts: 1 } }).length, 1);
    } finally {
        fs.rmSync(tmp, { recursive: true, force: true });
    }
});

test("no typed colour or system font in src/ beyond the allow-list", () => {
    assert.deepEqual(grown(counts(SRC), ALLOWED), []);
});

test("the allow-list is no looser than the code", () => {
    const found = counts(SRC);
    for (const [file, n] of Object.entries(ALLOWED)) {
        assert.deepEqual(found[file] || { colours: 0, fonts: 0 }, n, `${file}: record the lower count`);
    }
});

// Theme.paint skips an id it can't find, and an unpainted Rectangle is a white box: both are caught here
test("every painted id is in its component's XML, and every XML Rectangle gets a colour in code", () => {
    let painted = 0;
    for (const file of walk(path.join(SRC, "components")).filter((f) => f.endsWith(".xml"))) {
        const bs = file.replace(/\.xml$/, ".bs");
        if (!fs.existsSync(bs)) continue;
        const xml = code(file), src = code(bs), name = path.basename(bs);
        const ids = new Set();
        for (const call of src.match(/Theme\.paint\(m\.top, \[[\s\S]*?\]\s*\]\)/g) || []) {
            for (const [, id] of call.matchAll(/\["(\w+)", /g)) {
                assert.match(xml, new RegExp(`\\bid="${id}"`), `${name} paints ${id}`);
                ids.add(id);
                painted++;
            }
        }
        for (const [tag] of xml.matchAll(/<Rectangle\b[^>]*>/g)) {
            const id = /\bid="(\w+)"/.exec(tag)?.[1];
            assert.ok(id, `${name}: a Rectangle without an id can't be painted: ${tag}`);
            assert.ok(ids.has(id) || src.includes(`"${id}"`) || src.includes(`m.${id}.color = `), `${name}: nothing colours ${id}`);
        }
    }
    assert.ok(painted >= 130, `ids painted: ${painted}`);
});

test("one error colour and Inter on the deployed panels; Navy keeps its own shades", async (t) => {
    const r = await runSceneHarness(t, {
        main: "look-tokens.brs",
        nodes: ["components/common/ErrorPanel", "components/player/PlaybackInfoOverlay", "components/player/ChapterItem", "components/details/DetailsMenu",
            "components/library/FilterPanel"],
        components: [{ name: "LookGlobal", stub: "look-global.brs", iface: '<function name="choose" /><function name="shades" />' }],
    });
    assert.equal(r.cases, 3);
    assert.ok(r.checks >= 28, `checks run: ${r.checks}`);
});
