// (Instant Resume) MainScene's deployed suspend / resume handlers (customSuspend, customResume, resumeHome,
// settingsClosed, pop, stopPlayers, dropTop, ...) in a test scene (tests/brs/resume-scene.brs) with stand-in pages:
// back from the Roku home screen (reason "home") the stack returns to the same Home (profile, server and its gates
// kept, nothing resumes playing; Settings closed applies its changes as with Back); the screensaver, no or an
// unknown reason, a deep link and a stack without Home are left as before. MainScene.xml names the handlers.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runSceneHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");

test("MainScene.xml wires the Instant Resume handlers; the manifest asks for Instant Resume", () => {
    const x = fs.readFileSync(path.join(root, "build/staging/components/MainScene.xml"), "utf8");
    assert.match(x, /<customization suspendhandler="customSuspend" \/>/);
    assert.match(x, /<customization resumehandler="customResume" \/>/);
    assert.match(fs.readFileSync(path.join(root, "build/staging/manifest"), "utf8"), /^sdk_instant_resume=1$/m);
});

test("Instant Resume: back from the Roku home screen on Home; screensaver, no / unknown reason, deep link and sign-in unchanged; Settings' close effects kept", async (t) => {
    const r = await runSceneHarness(t, {
        main: "resume-home.brs",
        nodes: [],
        components: [{
            name: "ResumeTestScene", extends: "Scene", stub: "resume-scene.brs",
            iface: '<field id="deepLink" type="assocarray" /><function name="setup" /><function name="nodes" /><function name="openDialog" />'
                + '<function name="suspend" /><function name="resume" /><function name="back" /><function name="probe" />',
            parts: [{
                component: "components/MainScene.brs",
                names: ["customSuspend", "customResume", "pop", "stopPlayers", "dropTop", "top", "topIs", "closeDialog", "endLockPass", "stopNextAsk", "nowSecs"],
                optional: ["resumeHome", "settingsClosed"],
            }],
        }],
    });
    assert.equal(r.cases, 10);
    assert.ok(r.checks >= 78, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
