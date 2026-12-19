const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runHarness } = require("./component-harness");

const staging = path.resolve(__dirname, "../../build/staging");

// (v1.10.6) A parent PIN given on a limited profile's Home is a pass for that one action, not the lock lifted: a
// profile without a limit picked (its sign-in gone), Add profile, Switch Server (Home, Who's watching?, Settings),
// then Back to the limited Home: the server list is locked by that profile as before, and asks the PIN again. The
// lock moves only when a new Home commits (the deployed showHome calls lockCommitted).
test("parent PIN: a cancelled switch, Add profile or server list keeps the lock", async (t) => {
    const scene = fs.readFileSync(path.join(staging, "components/MainScene.brs"), "utf8");
    const home = scene.match(/^sub showHome\(server as object\)\n[\s\S]*?^end sub/m);
    assert.ok(home, "the deployed showHome");
    assert.match(home[0], /^\s*lockCommitted\(server\)$/m);
    assert.doesNotMatch(home[0], /m\.lock = invalid/);
    const r = await runHarness(t, {
        component: "components/MainScene.brs",
        names: ["runAct", "chooseProfile", "switchProfile", "openSignIn", "pop", "restoreCaller", "barTopIsTab", "settingsClosed", "lockServer", "lockCommitted", "endLockPass", "noteLock",
            "profileLimited", "guardedAct", "pickerGuard", "onWhoChosen", "onPinResult", "onSettingsAction"],
        stub: "parent-unlock.brs",
    });
    assert.equal(r.cases, 5);
    assert.ok(r.checks >= 60, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
