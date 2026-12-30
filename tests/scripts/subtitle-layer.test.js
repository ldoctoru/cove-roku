const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { Writable } = require("node:stream");
const brs = require("@rokucommunity/brs");
const mocks = require("../brs-mocks");
const { runHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const staging = process.env.COVE_SUBTITLE_TEST_STAGING || path.join(root, "build/staging");
const playerDir = "components/player";

test("subtitle labels follow the resume clock and a replacement cue batch", async (t) => {
    const pkg = fs.mkdtempSync(path.join(root, "build/subtitle-test-"));
    t.after(() => fs.rmSync(pkg, { recursive: true, force: true }));
    fs.mkdirSync(path.join(pkg, playerDir), { recursive: true });
    fs.copyFileSync(path.join(staging, "manifest"), path.join(pkg, "manifest"));
    fs.symlinkSync(path.join(staging, "source"), path.join(pkg, "source"), "dir");
    for (const ext of ["xml", "brs"]) {
        const file = path.join(playerDir, "SubtitleLayer." + ext);
        fs.copyFileSync(path.join(staging, file), path.join(pkg, file));
    }

    // Run the deployed tick and cue delivery with a deterministic clock and the real SceneGraph layer.
    // The interpreter does not run Roku network Tasks or render pixels.
    const player = fs.readFileSync(path.join(staging, playerDir, "PlayerScreen.brs"), "utf8");
    const methods = ["onSubTick", "showCues"].map((name) => {
        const match = player.match(new RegExp(`^sub ${name}\\(.*?^end sub`, "ms"));
        assert.ok(match, `missing deployed ${name}`);
        return match[0];
    });
    const main = path.join(pkg, "subtitle-layer.brs");
    fs.writeFileSync(main, [fs.readFileSync(path.join(root, "tests/brs/subtitle-layer.brs"), "utf8"), ...methods].join("\n"));
    const sources = ["SubSync", "Util"].map((name) => path.join(pkg, "source", name + ".brs"));
    let stdout = "";
    let stderr = "";
    const capture = (append) => new Writable({ write(chunk, _encoding, done) { append(chunk.toString()); done(); } });
    mocks.install();
    mocks.reset();
    await brs.execute([...sources, path.join(root, "tests/brs/assert.brs"), main], {
        root: pkg,
        stdout: capture((s) => { stdout += s; }),
        stderr: capture((s) => { stderr += s; }),
    });
    assert.equal(stderr, "");
    assert.match(stdout, /^RESULT 7 0$/m);
    assert.deepEqual(stdout.match(/^Cove: subtitle layer .*$/gm), [
        "Cove: subtitle layer cues 2 first 2.00 last 969.00",
        "Cove: subtitle layer drew first cue at 967.00",
        "Cove: subtitle layer cues 2 first 967.05 last 967.50",
        "Cove: subtitle layer drew first cue at 967.10",
    ]);
});

// (PLAYER-052) A word wider than the line is broken; lines that break at spaces stay as they were.
test("subtitle lines: a word wider than the line is broken", async (t) => {
    const r = await runHarness(t, {
        parts: [{ component: "components/player/SubtitleLayer.brs", names: ["wrapLine", "textWidth"], optional: ["breakWord"] }],
        stub: "subtitle-wrap.brs",
        measure: (text) => text.length * 20,
    });
    assert.equal(r.cases, 3);
    assert.equal(r.checks, 8);
});
