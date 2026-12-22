const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const { spawnSync } = require("node:child_process");

const step = fs.readFileSync(".github/workflows/build.yml", "utf8")
    .split("- name: Roku static analysis")[1].split("- name:")[0];
const script = step.split("\n").filter(line => /^\s*(set |java |if grep )/.test(line))
    .join("\n").replaceAll("/tmp/sca/sca.txt", "build/mock-sca.txt");

for (const [message, code, expected] of [["JVM failed", 7, 7], ["[ERROR] issue", 0, 1], ["clean", 0, 0]]) {
    test("analyzer handles " + message, () => {
        const run = spawnSync("bash", ["-e", "-c",
            `java() { echo '${message}' >&2; return ${code}; }\n${script}`]);
        assert.equal(run.status, expected);
        assert.equal(fs.readFileSync("build/mock-sca.txt", "utf8").trim(), message);
    });
}
