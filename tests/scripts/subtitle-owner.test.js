const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const { runHarness } = require("./component-harness");

test("Video suppresses late native captions throughout playback without changing system settings", () => {
    const base = "build/staging/components/player/PlayerScreen.";
    const xml = fs.readFileSync(base + "xml", "utf8");
    const code = fs.readFileSync(base + "brs", "utf8");
    assert.match(xml, /<Video\b[^>]*\bsuppressCaptions="true"/i);
    assert.doesNotMatch(code, /\.(globalCaptionMode|suppressCaptions|subtitleTracks|subtitleConfig)\s*=/i);
});

test("Cove owns text across switches and episodes, server owns only burn-in", async t => {
    await runHarness(t, {
        component: "components/player/PlayerScreen.brs",
        names: ["loadTextSub", "onPicked", "remapTracks"],
        stub: "subtitle-owner.brs"
    });
});
