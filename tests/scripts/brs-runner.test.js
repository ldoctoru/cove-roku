// node --test tests/scripts
// tests/run.js must fail a BrightScript test file that would otherwise pass silently: no test case, a declaration
// that looks like a test but isn't `sub test_<name>()`, or cases that make no assertion. Each fixture folder gets
// the real tests/brs/assert.brs and runs through the real runner on the build output (run `npm run build` first).
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("fs"), path = require("path"), os = require("os");
const { spawnSync } = require("child_process");

const ROOT = path.join(__dirname, "..", "..");
const RUNNER = path.join(ROOT, "tests", "run.js");

function run(files) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), "cove-runner-"));
    try {
        fs.copyFileSync(path.join(ROOT, "tests", "brs", "assert.brs"), path.join(dir, "assert.brs"));
        for (const [name, src] of Object.entries(files)) fs.writeFileSync(path.join(dir, name), src);
        const r = spawnSync(process.execPath, [RUNNER], { cwd: ROOT, encoding: "utf8", env: { ...process.env, COVE_BRS_TESTS: dir } });
        return { status: r.status, out: `${r.stdout}${r.stderr}` };
    } finally {
        fs.rmSync(dir, { recursive: true, force: true });
    }
}

const GOOD = "sub test_adds()\n    t_eq(1 + 1, 2, \"adds\")\nend sub\n\nsub test_ok()\n    t_ok(true, \"ok\")\nend sub\n";

test("a normal test file passes", () => {
    const r = run({ "good.test.brs": GOOD });
    assert.equal(r.status, 0, r.out);
    assert.match(r.out, /ok\s+good\.test\.brs: 2 cases, 2 checks passed/);
});

test("a file with no test case fails and names the file and the expected form", () => {
    const r = run({ "good.test.brs": GOOD, "empty.test.brs": "sub helper()\n    print \"x\"\nend sub\n" });
    assert.equal(r.status, 1, r.out);
    assert.match(r.out, /FAIL empty\.test\.brs: 0 cases/);
    assert.match(r.out, /FAIL empty\.test\.brs: no test cases: expected at least one sub test_<name>\(\)/);
    assert.match(r.out, /ok\s+good\.test\.brs/, "the other file still runs");
});

for (const [shape, decl] of [
    ["function instead of sub", "function test_fn() as boolean\n    t_ok(true, \"fn\")\n    return true\nend function\n"],
    ["a case with a parameter", "sub test_param(x as integer)\n    t_ok(true, \"param\")\nend sub\n"],
    ["no underscore after test", "sub testNoUnderscore()\n    t_ok(true, \"camel\")\nend sub\n"],
]) {
    test(`an unrecognized test declaration fails the file: ${shape}`, () => {
        const r = run({ "mixed.test.brs": GOOD + "\n" + decl });
        assert.equal(r.status, 1, r.out);
        assert.match(r.out, /FAIL mixed\.test\.brs: line 9: ".*" is not a test case; write sub test_<name>\(\)/);
    });
}

test("cases are found in any letter case, as BrightScript is case-insensitive", () => {
    const r = run({ "upper.test.brs": "Sub Test_Upper()\n    t_ok(true, \"upper\")\nEnd Sub\n" });
    assert.equal(r.status, 0, r.out);
    assert.match(r.out, /ok\s+upper\.test\.brs: 1 cases, 1 checks passed/);
});

test("cases that make no assertion fail the file", () => {
    const r = run({ "silent.test.brs": "sub test_nothing()\n    x = 1\nend sub\n" });
    assert.equal(r.status, 1, r.out);
    assert.match(r.out, /FAIL silent\.test\.brs: 1 cases ran but made no assertion/);
});

// (v1.10.5 CQ-04 round 2) BrightScript also starts a statement after a ":" separator: a declaration there is
// found like one at a line start, but not a ":" inside a string (with "" escapes) or a comment (' or REM)
for (const [shape, tail] of [
    ["a function after end sub", "end sub : function test_hidden() as boolean\n    t_ok(false, \"hidden\")\n    return true\nend function\n"],
    ["a case with a parameter after a statement", "end sub\nx = 1 : sub test_param(a as integer)\n    t_ok(false, \"param\")\nend sub\n"],
    ["no underscore, after two separators", "end sub\nx = 1 : y = \"a\" : SUB testCamel()\n    t_ok(false, \"camel\")\nend sub\n"],
]) {
    test(`a test declaration after a statement separator is checked: ${shape}`, () => {
        const r = run({ "mixed.test.brs": "sub test_one()\n    t_ok(true, \"one\")\n" + tail });
        assert.equal(r.status, 1, r.out);
        assert.match(r.out, /FAIL mixed\.test\.brs: line \d+: ".*test.*" is not a test case; write sub test_<name>\(\)/i);
    });
}

test("a case declared after a statement separator runs", () => {
    const r = run({ "colon.test.brs": "sub test_one()\n    t_ok(true, \"one\")\nend sub : sub test_two()\n    t_ok(true, \"two\")\nend sub\n" });
    assert.equal(r.status, 0, r.out);
    assert.match(r.out, /ok\s+colon\.test\.brs: 2 cases, 2 checks passed/);
});

for (const [shape, line] of [
    ["a colon inside a string", "    print \"note: sub test_x(1)\" : t_ok(true, \"s\")"],
    ["a doubled quote before the colon in a string", "    print \"say \"\"hi\"\": function test_q()\" : t_ok(true, \"q\")"],
    ["a colon inside a ' comment", "    t_ok(true, \"c\") ' later: sub test_x(1)"],
    ["a colon inside a REM comment", "    t_ok(true, \"r\")\n    REM later: function test_y()"],
    ["a REM comment after a separator", "    t_ok(true, \"r2\") : rem: sub test_z(1)"],
]) {
    test(`not a declaration: ${shape}`, () => {
        const r = run({ "control.test.brs": `sub test_one()\n${line}\nend sub\n` });
        assert.equal(r.status, 0, r.out);
        assert.match(r.out, /ok\s+control\.test\.brs: 1 cases, 1 checks passed/);
    });
}
