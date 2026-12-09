// node --test tests/scripts
// (v1.10.6 CQ-06) RELEASING.md's draft check ties the build provenance to the approved tag: the commit the tag
// names (peeled, `vX.Y.Z^{commit}`, not the annotated tag object) is handed to `gh attestation verify` as the
// source digest, with the tag as the source ref, so a zip built from any other commit fails the check. Where gh is
// installed, every flag the step uses must be one `gh attestation verify --help` lists (no network needed).
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("fs"), path = require("path");
const { spawnSync } = require("child_process");

const ROOT = path.join(__dirname, "..", "..");
const releasing = fs.readFileSync(path.join(ROOT, "RELEASING.md"), "utf8");

// The "Verify the draft" section's shell block
function verifyBlock() {
    const section = /^## 4\. Verify the draft\n([\s\S]*?)^## /m.exec(releasing);
    assert.ok(section, "RELEASING.md has the Verify the draft section");
    const block = /```sh\n([\s\S]*?)```/.exec(section[1]);
    assert.ok(block, "with a shell block");
    return block[1];
}

// The gh attestation verify command, continuation lines joined, without its comment
function attestationCommand() {
    const joined = verifyBlock().replace(/\\\n\s*/g, " ");
    const line = joined.split("\n").find((l) => /^\s*gh attestation verify /.test(l));
    assert.ok(line, "the draft check runs gh attestation verify");
    return line.replace(/\s+#.*$/, "");
}

test("releasing: the provenance's source commit must be the peeled release tag", () => {
    const block = verifyBlock();
    const peel = /^\s*(\w+)=\$\(git rev-parse "?vX\.Y\.Z\^\{commit\}"?\)/m.exec(block);
    assert.ok(peel, "the tag is peeled to its commit (git rev-parse vX.Y.Z^{commit})");
    const cmd = attestationCommand();
    assert.match(cmd, new RegExp(`--source-digest "?\\$${peel[1]}"?(\\s|$)`), "the peeled commit is the required source digest");
    assert.match(cmd, /--source-ref "?refs\/tags\/vX\.Y\.Z"?(\s|$)/, "the tag is the required source ref");
    assert.match(cmd, /-R ldoctoru\/cove-roku(\s|$)/, "for this repository");
});

test("releasing: the attestation flags exist in the installed gh", (t) => {
    const help = spawnSync("gh", ["attestation", "verify", "--help"], { encoding: "utf8" });
    if (help.error || help.status !== 0) {
        const reason = help.error ? "gh not found" : "gh has no attestation verify";
        console.log(`# SKIPPED gh flag check: ${reason}`);
        t.skip(reason);
        return;
    }
    const flags = attestationCommand().match(/--[a-z-]+/g) || [];
    assert.ok(flags.length >= 2, "flags found");
    for (const flag of flags) assert.ok(help.stdout.includes(flag + " "), `gh attestation verify knows ${flag}`);
});
