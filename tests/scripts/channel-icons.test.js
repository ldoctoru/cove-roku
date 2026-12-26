// node --test tests/scripts
// Runs the Python channel-icon test (tests/scripts/test_channel_icons.py: committed icons, splashes
// and logo = the scripts/make-channel-icons.py output, sizes, safe area, flat, no colour, on black) as part of `npm test`. It needs Python 3 with the
// Pillow version pinned in scripts/requirements.txt (another Pillow can draw different pixels). Without them this
// test is reported as SKIPPED with the reason, never as passed; CI's ui-assets job installs the pinned Pillow
// and runs the Python test directly, so the release gate always runs it.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("fs"), path = require("path");
const { spawnSync } = require("child_process");

const ROOT = path.join(__dirname, "..", "..");
const PYTHON = process.env.PYTHON || "python3";

function pinnedPillow() {
    const m = /^Pillow==(\S+)/m.exec(fs.readFileSync(path.join(ROOT, "scripts", "requirements.txt"), "utf8"));
    assert.ok(m, "scripts/requirements.txt pins Pillow");
    return m[1];
}

function python(args) {
    return spawnSync(PYTHON, ["-B", ...args], { cwd: ROOT, encoding: "utf8", env: { ...process.env, PYTHONDONTWRITEBYTECODE: "1" } });
}

// The reason to skip, or "" when the pinned Pillow is there
function missing(pin) {
    const probe = python(["-c", "import PIL; print(PIL.__version__)"]);
    if (probe.error) return `${PYTHON} not found`;
    if (probe.status !== 0) return `Pillow is not installed for ${PYTHON} (pip install -r scripts/requirements.txt)`;
    const version = probe.stdout.trim();
    return version === pin ? "" : `Pillow ${version} is not the pinned ${pin} (pip install -r scripts/requirements.txt)`;
}

// Needs no Pillow, so it runs everywhere: the size is in the PNG header (IHDR)
test("the manifest's icons and splashes exist at Roku's sizes", () => {
    const manifest = fs.readFileSync(path.join(ROOT, "src", "manifest"), "utf8");
    const sizes = {
        mm_icon_focus_fhd: [540, 405],
        mm_icon_focus_hd: [290, 218],
        splash_screen_fhd: [1920, 1080],
        splash_screen_hd: [1280, 720],
    };
    for (const [key, size] of Object.entries(sizes)) {
        const m = new RegExp(`^${key}=pkg:/(.+)$`, "m").exec(manifest);
        assert.ok(m, `the manifest sets ${key}`);
        const png = fs.readFileSync(path.join(ROOT, "src", m[1].trim()));
        assert.equal(png.toString("latin1", 1, 4), "PNG", key);
        assert.deepEqual([png.readUInt32BE(16), png.readUInt32BE(20)], size, key);
    }
});

test("channel icons match scripts/make-channel-icons.py (Python, pinned Pillow)", (t) => {
    const pin = pinnedPillow();
    const reason = missing(pin);
    if (reason) {
        console.log(`# SKIPPED channel icon test: ${reason}`);
        t.skip(reason);
        return;
    }
    const run = python(["-m", "unittest", "discover", "-s", "tests/scripts", "-p", "test_channel_icons.py", "-v"]);
    const output = `${run.stdout}${run.stderr}`;
    assert.equal(run.status, 0, output);
    assert.match(output, /Ran 8 tests/, output);
});
