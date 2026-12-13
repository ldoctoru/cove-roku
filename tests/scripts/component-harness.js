// (v1.10.4) Runs named subs/functions taken from a DEPLOYED component (build/staging/components/...brs) with a
// stub file from tests/brs/ around them (the stub holds Main, the fakes for everything the subs call that is not
// extracted, and the cases), plus every build/staging/source/*.brs and tests/brs/assert.brs. The same approach as
// player-failed-stop.test.js, shared by the v1.10.4 component tests.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { Writable } = require("node:stream");
const brs = require("@rokucommunity/brs");
const mocks = require("../brs-mocks");

const root = path.resolve(__dirname, "../..");
const staging = path.join(root, "build/staging");

// parts: [{ component, names }] to take subs from several components (or component + names for one)
// nodes: deployed SceneGraph components the stub creates for real (e.g. "components/player/SubtitleLayer"): their
// .xml and .brs are copied into the package, with the deployed source/ beside them for their script imports
// noHostObserve: observeField / unobserveField called from the stub's Main (no component host in the interpreter)
// are no-ops there and their errors are ignored, as in address-move.test.js; the caller checks the wiring itself
async function runHarness(t, { component, names, stub, parts, nodes, noHostObserve }) {
    const pkg = fs.mkdtempSync(path.join(root, "build/harness-test-"));
    t.after(() => fs.rmSync(pkg, { recursive: true, force: true }));
    fs.copyFileSync(path.join(staging, "manifest"), path.join(pkg, "manifest"));
    if (nodes && nodes.length) {
        fs.symlinkSync(path.join(staging, "source"), path.join(pkg, "source"), "dir");
        for (const node of nodes) {
            fs.mkdirSync(path.join(pkg, path.dirname(node)), { recursive: true });
            for (const ext of [".xml", ".brs"]) fs.copyFileSync(path.join(staging, node + ext), path.join(pkg, node + ext));
        }
    }
    const subs = (parts || [{ component, names }]).flatMap((part) => {
        const code = fs.readFileSync(path.join(staging, part.component), "utf8");
        return part.names.map((name) => {
            const match = code.match(new RegExp(`^(sub|function) ${name}\\(.*?^end \\1`, "ms"));
            assert.ok(match, `missing deployed ${name} in ${part.component}`);
            return match[0];
        });
    });
    const main = path.join(pkg, path.basename(stub));
    fs.writeFileSync(main, [fs.readFileSync(path.join(root, "tests/brs", stub), "utf8"), ...subs].join("\n"));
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
    const noHost = /^BRIGHTSCRIPT: ERROR: roSGNode\.(ObserveField|unObserveField): no active host node: /;
    const errors = stderr.split("\n").filter((l) => l.trim() && !(noHostObserve && noHost.test(l)));
    assert.deepEqual(errors, [], stdout.split("\n").filter((l) => l.startsWith("CASE ")).pop());
    assert.deepEqual(fails, []);
    const result = /^RESULT (\d+) (\d+)$/m.exec(stdout);
    assert.ok(result, "the harness finished");
    assert.equal(result[2], "0");
    return { checks: Number(result[1]), cases: (stdout.match(/^CASE /gm) || []).length, stdout };
}

module.exports = { runHarness };
