// node --test tests/scripts
// Glass3D v2 assets (PR1 of the review17 look): every g3_* PNG made by scripts/make-ui-assets.py exists at its
// size (read from the PNG header, no Pillow needed), every g3_ image Theme.bs names exists, and the generator
// writes no other g3_ file. The pixel checks (rim colours, fade, 9-patch markers) are in
// tests/scripts/test_ui_assets_g3.py, run here with the pinned Pillow and SKIPPED with the reason without it.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("fs"), path = require("path");
const { spawnSync } = require("child_process");

const ROOT = path.join(__dirname, "..", "..");
const UI = path.join(ROOT, "src", "images", "ui");
const PYTHON = process.env.PYTHON || "python3";

// file name -> [width, height] of the PNG (9-patches include their 1 px border)
const RING_STEPS = Array.from({ length: 21 }, (_, i) => i * 5);
const EXPECTED = {
    "g3_pill_accent_66.9.png": [266, 68],
    "g3_circle_66.png": [66, 66],
    "g3_card_r22.9.png": [66, 66],
    "g3_edge_r14.9.png": [58, 86],
    "g3_focus_pill_66.9.png": [214, 148],
    "g3_focus_circle_66.png": [146, 146],
    "g3_focus_card_r14.9.png": [146, 146],
    "g3_fog_pill_66.9.png": [134, 68],
    "g3_pill_focus_66.9.png": [134, 68],
    "g3_fog_circle_66.png": [66, 66],
    "g3_badge_r8.9.png": [26, 26],
    "g3_chip_r6.9.png": [22, 22],
    "g3_check_36.png": [36, 36],
    // (round 2) the gallery's bright art fixture (corners of the rounded cards), minimal
    "g3_fixture_bright.png": [8, 12],
    ...Object.fromEntries(RING_STEPS.map((p) => [`g3_ring_44_${String(p).padStart(3, "0")}.png`, [44, 44]])),
};

function pngSize(file) {
    const b = fs.readFileSync(file);
    assert.equal(b.toString("hex", 0, 8), "89504e470d0a1a0a", `${path.basename(file)} is a PNG`);
    assert.equal(b.toString("ascii", 12, 16), "IHDR", `${path.basename(file)} starts with IHDR`);
    return [b.readUInt32BE(16), b.readUInt32BE(20)];
}

test("every Glass3D v2 asset exists at its size", () => {
    for (const [name, size] of Object.entries(EXPECTED)) {
        const file = path.join(UI, name);
        assert.ok(fs.existsSync(file), `missing ${name}`);
        assert.deepEqual(pngSize(file), size, `${name} size`);
    }
});

test("no unexpected g3_ files in src/images/ui", () => {
    const extra = fs.readdirSync(UI).filter((n) => n.startsWith("g3_") && !(n in EXPECTED));
    assert.deepEqual(extra, []);
});

test("every g3_ image named in Theme.bs exists", () => {
    const src = fs.readFileSync(path.join(ROOT, "src", "source", "Theme.bs"), "utf8");
    const names = [...src.matchAll(/"(g3_[a-z0-9_]+\.(?:9\.)?png)"/g)].map((m) => m[1]);
    assert.ok(names.length >= 11, `Theme.bs names the g3 assets (found ${names.length})`);
    for (const n of names) assert.ok(n in EXPECTED && fs.existsSync(path.join(UI, n)), `Theme.bs names ${n}, not generated`);
    assert.match(src, /g3_ring_44_/, "Theme.bs builds the ring frame names");
    assert.ok(names.includes("g3_pill_focus_66.9.png"), "Theme.bs names the focused pill asset");
    assert.ok(names.includes("g3_fog_pill_66.9.png"), "Theme.bs keeps the legacy fogPill key");
    assert.match(src, /fogPill: LEGACY/, "Theme.bs marks fogPill legacy, not part of the focused pill");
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

test("Glass3D v2 asset pixels follow the mockup (Python, pinned Pillow)", (t) => {
    const reason = skipReason();
    if (reason) {
        console.log(`# SKIPPED Glass3D asset pixel test: ${reason}`);
        t.skip(reason);
        return;
    }
    const run = python(["-m", "unittest", "discover", "-s", "tests/scripts", "-p", "test_ui_assets_g3.py", "-v"]);
    const output = `${run.stdout}${run.stderr}`;
    assert.equal(run.status, 0, output);
    assert.match(output, /Ran \d+ tests/, output);
    assert.doesNotMatch(output, /skipped/i, output);
});
