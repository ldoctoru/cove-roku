// node --test tests/scripts
// Monochrome tvOS-style look, PR1 (review19): the mono_* PNGs made by scripts/make-ui-assets.py exist at their
// sizes (read from the PNG header, no Pillow needed), every mono_ image Theme.bs names exists, the generator
// writes no other mono_ file, and the Inter fonts are vendored with their licence and provenance and go into the
// package. The pixel checks are in tests/scripts/test_ui_assets_mono.py, run here with the pinned Pillow and
// SKIPPED with the reason without it.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("fs"), path = require("path"), crypto = require("crypto");
const { spawnSync } = require("child_process");

const ROOT = path.join(__dirname, "..", "..");
const UI = path.join(ROOT, "src", "images", "ui");
const FONTS = path.join(ROOT, "src", "fonts");
const PYTHON = process.env.PYTHON || "python3";

// file name -> [width, height] of the PNG (9-patches include their 1 px border)
const EXPECTED = {
    "mono_outline_r12.9.png": [42, 42],
    "mono_shadow_r12.9.png": [162, 162],
    "mono_capsule_rest_52.9.png": [106, 54],
    "mono_capsule_sel_52.9.png": [106, 54],
    "mono_capsule_focus_52.9.png": [106, 54],
    "mono_capsule_rest_56.9.png": [114, 58],
    "mono_capsule_sel_56.9.png": [114, 58],
    "mono_capsule_focus_56.9.png": [114, 58],
    "mono_capsule_rest_76.9.png": [154, 78],
    "mono_capsule_sel_76.9.png": [154, 78],
    "mono_capsule_focus_76.9.png": [154, 78],
    "mono_progress_track_6.9.png": [26, 8],
    "mono_progress_fill_6.9.png": [26, 8],
    "mono_badge_r6.9.png": [26, 26],
    "mono_check_30.png": [30, 30],
    "mono_see_all_66.png": [66, 66],
    "mono_error_56.png": [56, 48],
    "mono_spinner_128.png": [128, 128],
};
const RINGS = Array.from({ length: 21 }, (_, i) => `mono_ring_44_${String(i * 5).padStart(3, "0")}.png`);

const WEIGHTS = ["Regular", "Medium", "SemiBold", "Bold"];
const FONT_FILES = WEIGHTS.map((w) => `Inter-${w}.ttf`);
// (the font budget: four subset weights, about 0.94 MB raw; Roku packages stay far under the store limit)
const FONT_BUDGET = 1000000;

function pngSize(file) {
    const b = fs.readFileSync(file);
    assert.equal(b.toString("hex", 0, 8), "89504e470d0a1a0a", `${path.basename(file)} is a PNG`);
    assert.equal(b.toString("ascii", 12, 16), "IHDR", `${path.basename(file)} starts with IHDR`);
    return [b.readUInt32BE(16), b.readUInt32BE(20)];
}

const sha256 = (file) => crypto.createHash("sha256").update(fs.readFileSync(file)).digest("hex");
const themeSrc = () => fs.readFileSync(path.join(ROOT, "src", "source", "Theme.bs"), "utf8");

test("every mono asset exists at its size", () => {
    for (const [name, size] of Object.entries(EXPECTED)) {
        const file = path.join(UI, name);
        assert.ok(fs.existsSync(file), `missing ${name}`);
        assert.deepEqual(pngSize(file), size, `${name} size`);
    }
});

test("no unexpected mono_ files in src/images/ui", () => {
    const extra = fs.readdirSync(UI).filter((n) => n.startsWith("mono_") && !(n in EXPECTED) && !RINGS.includes(n) && !["mono_chip_r6.9.png", "mono_fixture_bright.png"].includes(n));
    assert.deepEqual(extra, []);
});

test("resume rings, hero chip and gallery art have their original sizes", () => {
    assert.deepEqual(pngSize(path.join(UI, "mono_chip_r6.9.png")), [22, 22]);
    assert.deepEqual(pngSize(path.join(UI, "mono_fixture_bright.png")), [8, 12]);
    for (const n of RINGS) assert.deepEqual(pngSize(path.join(UI, n)), [44, 44], n);
});

test("every mono_ image named in Theme.bs exists", () => {
    const names = [...themeSrc().matchAll(/"(mono_[a-z0-9_]+\.(?:9\.)?png)"/g)].map((m) => m[1]);
    assert.equal(new Set(names).size, Object.keys(EXPECTED).length, "Theme.bs names each mono asset once");
    for (const n of names) assert.ok(n in EXPECTED && fs.existsSync(path.join(UI, n)), `Theme.bs names ${n}, not generated`);
});

test("the Inter fonts are vendored with OFL.txt and SOURCE, nothing else", () => {
    assert.ok(fs.existsSync(FONTS), "src/fonts exists");
    assert.deepEqual(fs.readdirSync(FONTS).sort(), [...FONT_FILES, "OFL.txt", "SOURCE"].sort());
    for (const f of FONT_FILES) {
        const b = fs.readFileSync(path.join(FONTS, f));
        assert.equal(b.toString("hex", 0, 4), "00010000", `${f} is a TrueType font`);
    }
    const ofl = fs.readFileSync(path.join(FONTS, "OFL.txt"), "utf8");
    assert.match(ofl, /SIL OPEN FONT LICENSE Version 1\.1/i);
    assert.match(ofl, /Copyright \(c\) 2016 The Inter Project Authors/);
});

test("SOURCE records the Inter release and each font's sha256 and size", () => {
    const src = fs.readFileSync(path.join(FONTS, "SOURCE"), "utf8");
    assert.match(src, /Inter 4\.1/);
    assert.match(src, /SIL Open Font License 1\.1/);
    assert.match(src, /https:\/\/github\.com\/rsms\/inter\/releases\/download\/v4\.1\/Inter-4\.1\.zip/);
    assert.match(src, /pyftsubset/);
    for (const f of FONT_FILES) {
        const file = path.join(FONTS, f);
        const m = new RegExp(`${f.replace(".", "\\.")}\\s+sha256 ([0-9a-f]{64})\\s+(\\d+) bytes`).exec(src);
        assert.ok(m, `SOURCE lists ${f}`);
        assert.equal(m[1], sha256(file), `${f} sha256 matches SOURCE`);
        assert.equal(Number(m[2]), fs.statSync(file).size, `${f} size matches SOURCE`);
    }
});

test("the fonts stay within the size budget", () => {
    const total = FONT_FILES.reduce((n, f) => n + fs.statSync(path.join(FONTS, f)).size, 0);
    assert.ok(total < FONT_BUDGET, `fonts ${total} bytes, budget ${FONT_BUDGET}`);
});

test("the fonts go into the package and Theme.bs points at them", () => {
    const cfg = JSON.parse(fs.readFileSync(path.join(ROOT, "bsconfig.json"), "utf8"));
    assert.ok(cfg.files.includes("fonts/**/*"), "bsconfig.json packages src/fonts");
    const uris = [...themeSrc().matchAll(/"pkg:\/fonts\/([A-Za-z-]+\.ttf)"/g)].map((m) => m[1]);
    assert.deepEqual([...new Set(uris)].sort(), [...FONT_FILES].sort(), "Theme.bs names the four weights");
    const staged = path.join(ROOT, "build", "staging", "fonts");
    if (fs.existsSync(path.join(ROOT, "build", "staging", "manifest"))) {
        for (const f of [...FONT_FILES, "OFL.txt"]) assert.ok(fs.existsSync(path.join(staged, f)), `build stages fonts/${f}`);
    }
});

function python(args) {
    return spawnSync(PYTHON, ["-B", ...args], { cwd: ROOT, encoding: "utf8", env: { ...process.env, PYTHONDONTWRITEBYTECODE: "1" } });
}

function skipReason() {
    const m = /^Pillow==(\S+)/m.exec(fs.readFileSync(path.join(ROOT, "scripts", "requirements.txt"), "utf8"));
    assert.ok(m, "scripts/requirements.txt pins Pillow");
    const probe = python(["-c", "import PIL; print(PIL.__version__)"]);
    if (probe.error) return `${PYTHON} not found`;
    if (probe.status !== 0) return `Pillow is not installed for ${PYTHON} (pip install -r scripts/requirements.txt)`;
    const version = probe.stdout.trim();
    return version === m[1] ? "" : `Pillow ${version} is not the pinned ${m[1]} (pip install -r scripts/requirements.txt)`;
}

test("mono asset pixels follow the tokens (Python, pinned Pillow)", (t) => {
    const reason = skipReason();
    if (reason) {
        console.log(`# SKIPPED mono asset pixel test: ${reason}`);
        t.skip(reason);
        return;
    }
    const run = python(["-m", "unittest", "discover", "-s", "tests/scripts", "-p", "test_ui_assets_mono.py", "-v"]);
    const output = `${run.stdout}${run.stderr}`;
    assert.equal(run.status, 0, output);
    assert.match(output, /Ran \d+ tests/, output);
    assert.doesNotMatch(output, /skipped/i, output);
});

test("retired UI files and references stay out of the channel", () => {
    const src = path.join(ROOT, "src");
    const retired = /\b(?:g3(?:_|[A-Z]|\b)|GlassButton\b|glass3d\s*\()/i;
    for (const file of fs.readdirSync(src, { recursive: true })) {
        assert.doesNotMatch(file, retired);
        if (/\.(bs|brs|xml)$/i.test(file)) {
            const source = fs.readFileSync(path.join(src, file), "utf8");
            assert.doesNotMatch(source, retired, file);
            for (const [, name] of source.matchAll(/"pkg:\/images\/ui\/([^"]+\.png)"/gi)) {
                assert.ok(fs.existsSync(path.join(UI, name)), file + " references " + name);
            }
        }
    }
});
