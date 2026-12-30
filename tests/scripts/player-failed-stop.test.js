const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { Writable } = require("node:stream");
const brs = require("@rokucommunity/brs");
const mocks = require("../brs-mocks");

const root = path.resolve(__dirname, "../..");
const staging = path.join(root, "build/staging");

// (v1.10.3 PL-1 / JX-6) The deployed player's error-driven stops (PlayerScreen: video error, start watchdog,
// error panel, same-stream and converted retries, Back) with the player around them stubbed in
// tests/brs/player-failed-stop.brs: which Stopped reports go out, with which body, before which new stream;
// and (the real markIfWatched) which stops mark the title watched; and (PL-2) the chapter pick, Previous / Next
// Chapter and the delayed jump before and after the first frame.
const SUBS = ["startInMode", "start", "planStartAudio", "playbackInfoLines", "videoNodeText", "videoNodeObject",
    "resetSessionInfo", "sessionActive", "currentSessionReply", "updateSessionFacts",
    "recoveryCaps", "openRecoveryPicker", "dismissRecovery", "onRecoveryCancel", "onRecoveryPick", "retryFromPanel",
    "onErrorChoice", "onKeyEvent", "onFocusChanged", "onPbSession", "onMethodInfo", "report", "reportFailedStop", "retryConverted", "restartAt", "showPlayError", "onWatchdog",
    "onVideoError", "videoErrorText", "titleKey", "onEarlyEnd", "checkHealth", "onStall", "errorFallback", "close", "discardPending", "markIfWatched",
    // (PL-2) the chapter tools and the delayed jump
    "cancelAudioCheck", "switchAudioInPlace", "audioFacts", "audioRulesNow", "audioStepKey", "audioFallback", "rememberAudio", "onAudioSwitchCheck", "selectReplaySub", "loadTextSub", "onPicked", "seekToChapter", "jumpChapter", "applySeek", "currentPos", "clampSeek"];

test("player: failure reporting, quality recovery, session attribution and chapter seek guards", async (t) => {
    const pkg = fs.mkdtempSync(path.join(root, "build/player-failed-stop-test-"));
    t.after(() => fs.rmSync(pkg, { recursive: true, force: true }));
    fs.copyFileSync(path.join(staging, "manifest"), path.join(pkg, "manifest"));

    const player = fs.readFileSync(path.join(staging, "components/player/PlayerScreen.brs"), "utf8");
    const subs = SUBS.map((name) => {
        const match = player.match(new RegExp(`^(sub|function) ${name}\\(.*?^end \\1`, "ms"));
        assert.ok(match, `missing deployed ${name}`);
        return match[0]
            .replace('createObject("roSGNode", "Picker")', "t_picker()")
            .replace('createObject("roSGNode", "PlayTask")', "t_playTask()")
            .replaceAll("Subs_rokuMode()", '"Instant replay"').replaceAll("Subs_rokuLanguage()", '"english"');
    });
    for (const component of ["ErrorPanel", "Picker"]) {
        const child = fs.readFileSync(path.join(staging, "components/common", component + ".brs"), "utf8");
        subs.push(child.match(/^function onKeyEvent\(.*?^end function/ms)[0]
            .replace("onKeyEvent", component + "Key")
            .replaceAll("speakPanel(false)", "m.speak(false)"));
        if (component === "ErrorPanel") {
            // Keep the child component's m scope and capture the deployed Audio Guide text.
            subs.push(child.match(/^sub speakPanel\(.*?^end sub/ms)[0]
                .replace("Speak_isOn()", "true").replace("Speak_say(text)", "m.spoken = text"));
        }
    }
    const main = path.join(pkg, "player-failed-stop.brs");
    fs.writeFileSync(main, [fs.readFileSync(path.join(root, "tests/brs/player-failed-stop.brs"), "utf8"), ...subs].join("\n"));
    const sourceDir = path.join(staging, "source");
    const sources = fs.readdirSync(sourceDir).filter((f) => f.endsWith(".brs") && f !== "main.brs").sort().map((f) => path.join(sourceDir, f));

    let stdout = "";
    let stderr = "";
    const capture = (append) => new Writable({ write(chunk, _encoding, done) { append(chunk.toString()); done(); } });
    mocks.install();
    mocks.reset();
    await brs.execute([...sources, path.join(root, "tests/brs/assert.brs"), main], {
        root: pkg,
        stdout: capture((s) => { stdout += s; }),
        stderr: capture((s) => { stderr += s; }),
        noColor: true,
    });
    const fails = stdout.split("\n").filter((l) => l.startsWith("FAIL "));
    const errors = stderr.split("\n").filter((l) => l.trim());
    assert.deepEqual(errors, [], stdout.split("\n").filter((l) => l.startsWith("CASE ")).pop());
    assert.deepEqual(fails, []);
    const result = /^RESULT (\d+) (\d+)$/m.exec(stdout);
    assert.ok(result, "the harness finished");
    assert.equal(result[2], "0");
    assert.ok(Number(result[1]) >= 260, `checks run: ${result[1]}`);
    assert.equal((stdout.match(/^CASE /gm) || []).length, 23);
    t.diagnostic(`${result[1]} checks passed`);
});

// PLAYER-010 / PLAYER-028: the 10 s timer runs the health check, and a state change, a jump and a new title restart it
test("player: the health check is wired", () => {
    const player = fs.readFileSync(path.join(staging, "components/player/PlayerScreen.brs"), "utf8");
    const body = (name) => player.match(new RegExp(`^sub ${name}\\(.*?^end sub`, "ms"))[0];
    assert.match(body("onProgressTimer"), /if checkHealth\(\) then/);
    for (const name of ["onState", "noteJump", "resetState"]) assert.match(body(name), /m\.health = invalid/, name);
});
