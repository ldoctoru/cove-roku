const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runHarness } = require("./component-harness");

const staging = path.resolve(__dirname, "../../build/staging");

// (v1.10.5 SE-04) Profile switch, server selection and sign-in save the selection before anything opens for it; a
// refused write, flush or rollback keeps the previous profile and server (at once, after a later flush, after a
// restart) and shows the "Couldn't save" note; profile and active server change in one save.
test("selection: a refused save keeps the previous profile and server, nothing opens", async (t) => {
    const scene = fs.readFileSync(path.join(staging, "components/MainScene.brs"), "utf8");
    // (the harness's showHome stands for the deployed one's first statement: the gate)
    assert.match(scene, /^sub showHome\(server as object\)\n(?:\s*'.*\n)*\s*if not homeSaved\(server\) then\n\s*return\n\s*end if\n/m);
    const r = await runHarness(t, {
        component: "components/MainScene.brs",
        names: ["switchProfile", "saveSignIn", "onValidate", "homeSaved"],
        stub: "selection-gate.brs",
    });
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 600, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
