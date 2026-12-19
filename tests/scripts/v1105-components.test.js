const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runHarness } = require("./component-harness");

const staging = path.resolve(__dirname, "../../build/staging");

// (v1.10.5 SE-04) Profile switch, server selection and sign-in save the selection before anything opens for it; a
// refused write, flush or rollback keeps the previous profile and server (at once, after a later flush, after a
// restart) and shows the "Couldn't save" note; profile and active server change in one save. A pending sign-in
// doesn't take Home's server: refused, then Back, Home's actions (and the Home Settings rebuilds) stay with the
// profile saved before; tried again, it opens. A saved profile whose sign-in has gone stays pending (same server or
// another): nothing is saved for it until its sign-in save, which saves the profile and its server together; Back or a
// refused save leave the previous profile and server selected and on Home (Codex's review_tokenless_profile probe).
test("selection: a refused save keeps the previous profile and server, nothing opens", async (t) => {
    const scene = fs.readFileSync(path.join(staging, "components/MainScene.brs"), "utf8");
    // (the harness's showHome stands for the deployed one's first statement: the gate)
    assert.match(scene, /^sub showHome\(server as object\)\n(?:\s*'.*\n)*\s*if not homeSaved\(server\) then\n\s*return\n\s*end if\n/m);
    const r = await runHarness(t, {
        component: "components/MainScene.brs",
        names: ["switchProfile", "saveSignIn", "onValidate", "homeSaved", "openSignIn", "signIn", "newSignInAttempt",
            "signInCurrent", "onSignIn", "signedIn", "pop", "restoreCaller", "barTopIsTab", "settingsClosed", "endLockPass", "onHomeAction"],
        stub: "selection-gate.brs",
    });
    assert.equal(r.cases, 13);
    assert.ok(r.checks >= 600, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.10.5 CQ-01) The same subtitle track picked again: a whole-track answer asked before the reload is dropped (not
// drawn, not cached) in either order, the reload asks for its own whole track, and an ordinary restart still waits
// for the whole track on its way. Each download writes a file of its own (also across players: a closed player's
// late task can't write into the next player's file, and is told to discard), and a reload deletes the file it
// supersedes, so ten reloads leave one file for the track.
test("subtitles: a reload drops the whole track asked before it", async (t) => {
    const r = await runHarness(t, {
        component: "components/player/PlayerScreen.brs",
        parts: [
            { component: "components/player/PlayerScreen.brs", names: ["loadTextSub", "reuseSubLoad", "staleSubLoads", "subKeyFor",
                "clearSubs", "startSubLoad", "startSubDownload", "requestSubPart", "onSubProbe", "subCachePath", "rememberSubCache",
                "forgetSubCache", "onResponse", "discardPending", "subOutputPath"] },
            { component: "components/tasks/ApiTask.brs", names: ["saveCached"] },
        ],
        stub: "subtitle-reload.brs",
    });
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 30, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.10.5 CQ-02) The deployed subtitle path end to end as far as the interpreter goes: the ApiTask answer through
// the response observer (onResponse → onSubProbe → showCues) into the real SubtitleLayer, the real subtitle clock
// (syncSubClock / subClockNow / Subs.clockAt) moved by the Video state and position callbacks (onState /
// onPosition, with the seek guard of noteJump) and drawn by onSubTick. Stubbed: the Video node, the timer, the
// wall time, the ApiTask and the rest of the player (see tests/brs/subtitle-clock.brs).
test("subtitles: resume, partial then whole track, pause mid-cue, seek with a stale report", async (t) => {
    const r = await runHarness(t, {
        component: "components/player/PlayerScreen.brs",
        names: ["onResponse", "onSubProbe", "requestSubPart", "subOutputPath", "showCues", "liftSubs", "onSubTick", "subClockNow",
            "syncSubClock", "onState", "onPosition", "subSyncReport", "noteJump", "resetSubSync"],
        stub: "subtitle-clock.brs",
        nodes: ["components/player/SubtitleLayer"],
    });
    assert.equal(r.cases, 2);
    assert.ok(r.checks >= 30, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
