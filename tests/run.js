// Unit tests for the pure BrightScript namespaces, run on the BUILD OUTPUT (build/staging/source/*.brs, what
// ships in the zip) with the Node BrightScript interpreter @rokucommunity/brs. Run `npm run build` first;
// `npm test` does both.
//
// Each tests/brs/*.test.brs holds `sub test_<name>()` cases that call the t_* asserts in tests/brs/assert.brs.
// The runner loads every source file except main.brs, the asserts and one test file, and generates a Main that
// runs each test_ sub in order. Each test file gets a fresh interpreter and an empty registry (brs-mocks.js).
// A runtime error stops that file and counts as a failure. So does a file with no `sub test_<name>()` case, a
// declaration that looks like a test but isn't that form (`function test_x()`, `sub test_x(arg)`, `sub testX()`),
// or a run that made no assertion: none of them may pass silently.
const fs = require("fs"), path = require("path"), os = require("os");
const { Writable } = require("stream");
const brs = require("@rokucommunity/brs");
const mocks = require("./brs-mocks");

const ROOT = path.join(__dirname, "..");
const STAGING = path.join(ROOT, "build", "staging");
const SOURCE = path.join(STAGING, "source");
// (COVE_BRS_TESTS: another folder of test files with its own assert.brs, for tests/scripts/brs-runner.test.js)
const TESTS = process.env.COVE_BRS_TESTS ? path.resolve(process.env.COVE_BRS_TESTS) : path.join(__dirname, "brs");
const CASE_FORM = "sub test_<name>() with no parameters";

if (!fs.existsSync(SOURCE)) {
    console.error("tests: build/staging/source is missing; run `npm run build` first");
    process.exit(1);
}
mocks.install();

const sources = fs.readdirSync(SOURCE).filter((f) => f.endsWith(".brs") && f !== "main.brs").sort().map((f) => path.join(SOURCE, f));
const only = process.argv[2]; // optional: a part of a test file name
const files = fs.readdirSync(TESTS).filter((f) => f.endsWith(".test.brs") && (!only || f.includes(only))).sort();
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "cove-tests-"));
// (the interpreter's root holds only the manifest, so it doesn't scan the SceneGraph components)
fs.copyFileSync(path.join(STAGING, "manifest"), path.join(tmp, "manifest"));

function capture() {
    let text = "";
    const stream = new Writable({ write(chunk, _enc, done) { text += chunk.toString(); done(); } });
    return { stream, text: () => text };
}

async function runFile(file) {
    const src = fs.readFileSync(path.join(TESTS, file), "utf8");
    const { cases, problems } = discover(src);
    if (problems.length || !cases.length) {
        const why = problems.length ? problems : [`no test cases: expected at least one ${CASE_FORM}`];
        return { file, pass: 0, fail: why.length, cases: cases.length, report: why.map((p) => `FAIL ${file}: ${p}`) };
    }
    const main = ["sub Main()", `    t_begin("${file}")`]
        .concat(cases.flatMap((c) => [`    t_case("${c}")`, `    ${c}()`]))
        .concat(["    t_end()", "end sub", ""]).join("\n");
    const mainFile = path.join(tmp, file.replace(/\.test\.brs$/, ".main.brs"));
    fs.writeFileSync(mainFile, main);
    mocks.reset();
    const out = capture(), err = capture();
    let crash = "";
    try {
        await brs.execute([...sources, path.join(TESTS, "assert.brs"), path.join(TESTS, file), mainFile],
            { root: tmp, stdout: out.stream, stderr: err.stream, noColor: true });
    } catch (e) {
        crash = e && e.message ? e.message : String(e);
    }
    const lines = out.text().split("\n");
    const result = lines.map((l) => /^RESULT (\d+) (\d+)$/.exec(l.trim())).find(Boolean);
    const fails = lines.filter((l) => l.startsWith("FAIL "));
    const errText = (err.text() + (crash ? "\n" + crash : "")).trim();
    if (!result || errText) {
        const last = lines.filter((l) => l.startsWith("CASE ")).pop();
        return { file, pass: Number(result ? result[1] : 0), fail: fails.length + 1, cases: cases.length, report: [`FAIL ${file}: stopped${last ? " in " + last.slice(5) : ""}`, ...fails, errText].filter(Boolean) };
    }
    if (Number(result[1]) + Number(result[2]) === 0) {
        return { file, pass: 0, fail: 1, cases: cases.length, report: [`FAIL ${file}: ${cases.length} cases ran but made no assertion`] };
    }
    return { file, pass: Number(result[1]), fail: Number(result[2]), cases: cases.length, report: fails };
}

// The test cases of a file, in order, and every declaration that looks like a test but isn't a case: a sub or
// function whose name starts with "test" (any case) that isn't `sub test_<name>()`
function discover(src) {
    const cases = [], problems = [];
    src.split(/\r?\n/).forEach((line, i) => {
        const decl = /^\s*(sub|function)\s+(test\w*)/i.exec(line);
        if (!decl) return;
        const ok = /^\s*sub\s+(test_[A-Za-z0-9_]+)\s*\(\s*\)/i.exec(line);
        if (ok) cases.push(ok[1]);
        else problems.push(`line ${i + 1}: "${line.trim()}" is not a test case; write ${CASE_FORM}`);
    });
    return { cases, problems };
}

(async () => {
    let pass = 0, fail = 0;
    for (const f of files) {
        const r = await runFile(f);
        pass += r.pass;
        fail += r.fail;
        console.log(`${r.fail ? "FAIL" : "ok  "} ${f}: ${r.cases} cases, ${r.pass} checks passed${r.fail ? `, ${r.fail} failed` : ""}`);
        for (const line of r.report) console.log("    " + line.replace(/\n/g, "\n    "));
    }
    fs.rmSync(tmp, { recursive: true, force: true });
    if (!files.length) { console.error("tests: no test files"); process.exit(1); }
    console.log(`brs tests: ${pass} checks passed, ${fail} failed (${files.length} files, ${sources.length} source files)`);
    process.exit(fail ? 1 : 0);
})();
