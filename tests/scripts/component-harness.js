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

// The named subs / functions taken from deployed components: parts = [{ component, names, optional }] (optional:
// names taken when the deployed component has them, so a run against an older build fails on behaviour)
function deployedSubs(parts) {
    return parts.flatMap((part) => {
        const code = fs.readFileSync(path.join(staging, part.component), "utf8");
        const find = (name) => code.match(new RegExp(`^(sub|function) ${name}\\(.*?^end \\1`, "ms"));
        const subs = part.names.map((name) => {
            const match = find(name);
            assert.ok(match, `missing deployed ${name} in ${part.component}`);
            return match[0];
        });
        for (const name of part.optional || []) {
            const match = find(name);
            if (match) subs.push(match[0]);
        }
        return subs;
    });
}

// (v1.23.0) The interpreter's own Timer has a function-typed fire that never notifies an observer, so a component
// whose timers a test must fire is copied with <Timer ...> read as <TimerStub ...>: the same fields, fire a
// boolean that notifies. Only the copy in the test package changes; the deployed XML is read as it is.
const TIMER_STUB = [
    '<?xml version="1.0" encoding="utf-8" ?>',
    '<component name="TimerStub" extends="Node">',
    "    <interface>",
    '        <field id="control" type="string" />',
    '        <field id="repeat" type="boolean" />',
    '        <field id="duration" type="float" />',
    '        <field id="running" type="boolean" />',
    '        <field id="fire" type="boolean" alwaysNotify="true" />',
    "    </interface>",
    "</component>",
    "",
].join("\n");

function newPackage(t, nodes, timerStub) {
    const pkg = fs.mkdtempSync(path.join(root, "build/harness-test-"));
    t.after(() => fs.rmSync(pkg, { recursive: true, force: true }));
    fs.copyFileSync(path.join(staging, "manifest"), path.join(pkg, "manifest"));
    if (nodes) {
        fs.symlinkSync(path.join(staging, "source"), path.join(pkg, "source"), "dir");
        for (const node of nodes) {
            fs.mkdirSync(path.join(pkg, path.dirname(node)), { recursive: true });
            for (const ext of [".xml", ".brs"]) fs.copyFileSync(path.join(staging, node + ext), path.join(pkg, node + ext));
            if (timerStub) {
                const xml = path.join(pkg, node + ".xml");
                fs.writeFileSync(xml, fs.readFileSync(xml, "utf8").replace(/<Timer(\s)/g, "<TimerStub$1"));
            }
        }
        if (timerStub) {
            fs.mkdirSync(path.join(pkg, "components/test"), { recursive: true });
            fs.writeFileSync(path.join(pkg, "components/test/TimerStub.xml"), TIMER_STUB);
        }
    }
    return pkg;
}

function deployedSources() {
    const sourceDir = path.join(staging, "source");
    return fs.readdirSync(sourceDir).filter((f) => f.endsWith(".brs") && f !== "main.brs").sort();
}

// parts: [{ component, names }] to take subs from several components (or component + names for one)
// nodes: deployed SceneGraph components the stub creates for real (e.g. "components/player/SubtitleLayer"): their
// .xml and .brs are copied into the package, with the deployed source/ beside them for their script imports
// noHostObserve: observeField / unobserveField called from the stub's Main (no component host in the interpreter)
// are no-ops there and their errors are ignored, as in address-move.test.js; the caller checks the wiring itself
// measure: (text, size, fontUri) => px, the device's text measurement for this run (measuringLabels)
// replace: [[text, by], ...] swapped in the extracted subs (e.g. a createObject of a component the interpreter lacks)
async function runHarness(t, { component, names, stub, parts, nodes, noHostObserve, measure, replace }) {
    const pkg = newPackage(t, nodes && nodes.length ? nodes : null);
    const subs = deployedSubs(parts || [{ component, names }])
        .map((code) => (replace || []).reduce((c, [text, by]) => c.replaceAll(text, by), code));
    const main = path.join(pkg, path.basename(stub));
    fs.writeFileSync(main, [fs.readFileSync(path.join(root, "tests/brs", stub), "utf8"), ...subs].join("\n"));
    if (measure) measuringLabels(t, measure);
    return execute(pkg, main, noHostObserve);
}

// (review19 PR4 round 1) The interpreter measures no text (a Label's boundingRect is always 0 wide), so code that
// fits text by measuring can't be checked. measure(text, size, fontUri) stands in for the device's font metrics:
// every Label created during the test reports boundingRect().width = measure(its text, its font's size and uri)
// on one line (its own width when it wraps and is narrower) and one line high (its font's size), or measure's
// { width, height } for a text the device wraps onto several lines. Only the device boundary changes; the
// deployed code measures as on the device. Removed after the test.
function measuringLabels(t, measure) {
    const T = brs.types;
    const str = (v) => new T.BrsString(v);
    const make = (name) => {
        const label = new T.Label([], name);
        const rect = new T.Callable("boundingRect", {
            signature: { args: [], returns: T.ValueKind.Dynamic },
            impl: () => {
                const font = label.get(str("font"));
                const size = font instanceof T.RoSGNode ? Number(font.get(str("size")).getValue()) : 0;
                const uri = font instanceof T.RoSGNode ? String(font.get(str("uri")).getValue()) : "";
                const text = String(label.get(str("text")).getValue());
                const got = text === "" ? 0 : measure(text, size, uri);
                let w = typeof got === "object" ? got.width : got;
                const h = typeof got === "object" ? got.height : size;
                const box = Number(label.get(str("width")).getValue());
                if (label.get(str("wrap")).toBoolean() && box > 0 && w > box) w = box;
                return T.toAssociativeArray({ x: 0, y: 0, width: w, height: h });
            },
        });
        label.boundingRect = rect;
        label.methods.set("boundingrect", rect);
        return label;
    };
    T.NodeFactory.addNodeTypes([["Label", make]]);
    t.after(() => T.NodeFactory.additionalNodes.delete("label"));
}

// (review19 PR3 round 1) Test components made of deployed code: each of components = { name, extends, iface,
// stub, parts } becomes components/test/<name>.xml / .brs: its interface (iface, XML), the fakes in tests/brs/<stub>
// and the subs named in parts taken from the deployed components, with every deployed source/ script. So the real
// handlers run as on the device: in their own component (their own m), with focus, focusedChild and field
// observers, and keys sent by Main through _brs_.triggerKeyEvent go to the focused node's onKeyEvent first, then
// up its ancestors' (a page, then the scene). Main (main: tests/brs/<main>) holds the cases and the asserts.
// (review19 PR7) children: optional XML for the test component's <children> (e.g. fragments of a deployed
// component's XML, so the extracted subs find the real nodes by id)
// measure: as runHarness's (measuringLabels)
async function runSceneHarness(t, { main, components, nodes, measure, timerStub }) {
    const pkg = newPackage(t, nodes || [], timerStub);
    if (measure) measuringLabels(t, measure);
    fs.mkdirSync(path.join(pkg, "components/test"), { recursive: true });
    const scripts = deployedSources().map((f) => `pkg:/source/${f}`);
    for (const c of components) {
        const code = [fs.readFileSync(path.join(root, "tests/brs", c.stub), "utf8"), ...deployedSubs(c.parts || [])].join("\n");
        fs.writeFileSync(path.join(pkg, "components/test", `${c.name}.brs`), code);
        const xml = ['<?xml version="1.0" encoding="utf-8" ?>', `<component name="${c.name}" extends="${c.extends || "Group"}">`]
            .concat([...scripts.filter((url) => !c.stubSources?.includes(path.basename(url))), `pkg:/components/test/${c.name}.brs`].map((u) => `    <script type="text/brightscript" uri="${u}" />`))
            .concat(["    <interface>", c.iface || "", "    </interface>"])
            .concat(c.children ? ["    <children>", c.children, "    </children>"] : [])
            .concat(["</component>", ""]);
        fs.writeFileSync(path.join(pkg, "components/test", `${c.name}.xml`), xml.join("\n"));
    }
    const mainFile = path.join(pkg, path.basename(main));
    fs.copyFileSync(path.join(root, "tests/brs", main), mainFile);
    return execute(pkg, mainFile, false);
}

async function execute(pkg, main, noHostObserve) {
    const sources = deployedSources().map((f) => path.join(staging, "source", f));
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

module.exports = { runHarness, runSceneHarness };
