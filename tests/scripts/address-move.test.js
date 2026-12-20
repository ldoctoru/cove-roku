const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { Writable } = require("node:stream");
const brs = require("@rokucommunity/brs");
const mocks = require("../brs-mocks");

const root = path.resolve(__dirname, "../..");
const staging = path.join(root, "build/staging");

// (v1.10.3 SE-01) The deployed address-move flow (MainScene: ask → Use New Address / Cancel → identity check →
// save, then the old sessions' logouts) with the scene stubbed in tests/brs/address-move.brs. The dialog and the
// ApiTask are stand-ins (the interpreter has no StandardMessageDialog and runs no network Tasks).
const FAKES = {
    "StandardMessageDialog.xml": `<?xml version="1.0" encoding="utf-8" ?>
<component name="StandardMessageDialog" extends="Group">
    <interface>
        <field id="title" type="string" />
        <field id="message" type="array" />
        <field id="buttons" type="array" />
        <field id="buttonSelected" type="integer" value="-1" />
        <field id="wasClosed" type="boolean" />
    </interface>
</component>
`,
    "ApiTask.xml": `<?xml version="1.0" encoding="utf-8" ?>
<component name="ApiTask" extends="Node">
    <interface>
        <field id="request" type="assocarray" />
        <field id="response" type="assocarray" />
        <field id="control" type="string" />
    </interface>
</component>
`,
    "QuickConnectTask.xml": `<?xml version="1.0" encoding="utf-8" ?>
<component name="QuickConnectTask" extends="Node">
    <interface>
        <field id="server" type="assocarray" />
        <field id="code" type="string" />
        <field id="result" type="assocarray" />
        <field id="error" type="string" />
        <field id="cancel" type="boolean" />
        <field id="control" type="string" />
    </interface>
</component>
`,
    "Screen.xml": `<?xml version="1.0" encoding="utf-8" ?>
<component name="Screen" extends="Group">
    <interface>
        <field id="screenId" type="string" />
        <field id="items" type="array" />
        <field id="status" type="string" />
        <field id="code" type="string" />
    </interface>
</component>
`,
};
// (v1.10.3 SE-01) and the sign-in answers: password, Quick Connect and the one held for a parent PIN
const SUBS = ["request", "probeStatus", "addProbed", "moveSignOut", "askAddressMove", "onMoveButton", "onMoveCheck", "isTopScreen",
    "foundItems", "foundAddress", "pickFound",
    "validate", "onValidate", "authExpired", "authConfirmed", "onAuthExpiredCheck", "homeOwnerKey", "nowSecs",
    "signIn", "newSignInAttempt", "signInCurrent", "onSignIn", "signedIn", "saveHeldSignIn", "saveSignIn",
    "startQuickConnect", "stopQuickConnect", "onQcResult",
    // (round 5) every Quick Connect observer, through the same check
    "dispatchResponse", "onUsers", "qcEventCurrent", "onQcCode", "onQcError", "showSignInItems",
    // (round 5, SE-04) the last profile's sign-out (runs as t_realSignOut: runAct's acts keep the harness stub)
    "signOut",
    // (round 4) the sign-in screen opened again, and the parent PIN of a held sign-in
    "openSignIn", "heldSignInDue", "onPinResult", "runAct",
    // (v1.10.6) the lock moves only when a new Home commits: showHome's lockCommitted
    "lockCommitted", "endLockPass", "noteLock"];

test("address move: token-free identity check, logouts only to the old origin, nothing moves on a refused save; stale sign-in answers and PIN results dropped", async (t) => {
    const pkg = fs.mkdtempSync(path.join(root, "build/address-move-test-"));
    t.after(() => fs.rmSync(pkg, { recursive: true, force: true }));
    fs.mkdirSync(path.join(pkg, "components/fakes"), { recursive: true });
    fs.copyFileSync(path.join(staging, "manifest"), path.join(pkg, "manifest"));
    for (const [name, xml] of Object.entries(FAKES)) fs.writeFileSync(path.join(pkg, "components/fakes", name), xml);

    const scene = fs.readFileSync(path.join(staging, "components/MainScene.brs"), "utf8");
    const subs = SUBS.map((name) => {
        const match = scene.match(new RegExp(`^(sub|function) ${name}\\(.*?^end \\1`, "ms"));
        assert.ok(match, `missing deployed ${name}`);
        // (the real request() runs under another name, the harness's request() records its arguments around it)
        if (name === "signOut") return match[0].replace(/^sub signOut\(/, "sub t_realSignOut(");
        return name === "request" ? match[0].replace(/^sub request\(/, "sub t_realRequest(") : match[0];
    });
    const main = path.join(pkg, "address-move.brs");
    fs.writeFileSync(main, [fs.readFileSync(path.join(root, "tests/brs/address-move.brs"), "utf8"), ...subs].join("\n"));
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
    // (observeField needs a component host in the interpreter: those calls are no-ops here, the button press is
    // handed to onMoveButton by the harness, and the wiring is checked on the deployed source below)
    const errors = stderr.split("\n").filter((l) => l.trim() && !/^BRIGHTSCRIPT: ERROR: roSGNode\.(ObserveField|unObserveField): no active host node: /.test(l));
    assert.deepEqual(errors, [], stdout.split("\n").filter((l) => l.startsWith("CASE ")).pop());
    assert.match(subs[SUBS.indexOf("askAddressMove")], /d\.observeField\("buttonSelected", "onMoveButton"\)/);
    for (const [field, handler] of [["code", "onQcCode"], ["result", "onQcResult"], ["error", "onQcError"]]) {
        assert.match(subs[SUBS.indexOf("startQuickConnect")], new RegExp(`m\\.qcTask\\.observeField\\("${field}", "${handler}"\\)`));
    }
    assert.deepEqual(fails, []);
    const result = /^RESULT (\d+) (\d+)$/m.exec(stdout);
    assert.ok(result, "the harness finished");
    assert.equal(result[2], "0");
    assert.ok(Number(result[1]) >= 80, `checks run: ${result[1]}`);
    assert.equal((stdout.match(/^CASE /gm) || []).length, 24);
    t.diagnostic(`${result[1]} checks passed`);
});
