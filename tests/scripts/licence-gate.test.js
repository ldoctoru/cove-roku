// node --test tests/scripts
// Licence and trademark gate for the monochrome tvOS-style look (review19 build plan section 1). The look follows
// the design spec of Silo Roku (Silo-Server/silo-roku, AGPL-3.0); view files adapted from it later stay AGPL-3.0.
// The Silo name, logo and wordmark are trademarks and are not licensed, so:
// - no "silo" (any case) in src/ (file contents or names), except on an attribution comment line that carries
//   ATTRIBUTION ("' Adapted from Silo Roku (AGPL-3.0), ..." / "<!-- Adapted from Silo Roku (AGPL-3.0) ... -->");
// - none of Silo's brand images (images/brand at c3223d5, matched by sha256 and by name) anywhere in the repo;
// - NOTICE and the README licence section document the AGPL-3.0 part and the Inter OFL fonts; LICENSE stays GPL-3.0.
// Self-contained: needs no clone of the upstream repository.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("fs"), path = require("path"), os = require("os"), crypto = require("crypto");

const ROOT = path.join(__dirname, "..", "..");
const ATTRIBUTION = "Adapted from Silo Roku (AGPL-3.0)";
const UPSTREAM_COMMIT = "c3223d5";
// images/brand of Silo-Server/silo-roku at c3223d5
const BRAND = {
    "server_mark.png": "16dee47b86c29dd27f35e5870f1115b555aab6904bfc9c9343d08f8869171328",
    "wordmark.png": "97627bc792201c96e3ed25e7aa80c23fef87a5998d194afa78a577a37d4ac05e",
};
const BINARY = new Set([".png", ".jpg", ".jpeg", ".ttf", ".otf", ".zip", ".gif", ".webp"]);
const SKIP_DIRS = new Set([".git", "node_modules", "build", "out", ".tmp"]);

function walk(dir, out = []) {
    for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
        if (e.isSymbolicLink()) continue;
        const p = path.join(dir, e.name);
        if (e.isDirectory()) {
            if (!SKIP_DIRS.has(e.name)) walk(p, out);
        } else if (e.isFile()) out.push(p);
    }
    return out;
}

const COMMENT = /^\s*('|<!--|#|\/\/|\*|rem\s)/i;

// The "silo" hits in a tree: [relative path:line, text] for contents, [relative path, "file name"] for names.
function siloHits(dir) {
    const hits = [];
    for (const file of walk(dir)) {
        const rel = path.relative(dir, file);
        if (/silo/i.test(rel)) hits.push([rel, "file name"]);
        if (BINARY.has(path.extname(file).toLowerCase())) continue;
        fs.readFileSync(file, "utf8").split(/\r?\n/).forEach((line, i) => {
            if (!/silo/i.test(line)) return;
            const attributed = COMMENT.test(line) && line.includes(ATTRIBUTION) && !/silo/i.test(line.replace(ATTRIBUTION, ""));
            if (!attributed) hits.push([`${rel}:${i + 1}`, line.trim()]);
        });
    }
    return hits;
}

function brandHits(dir) {
    const hashes = new Set(Object.values(BRAND));
    return walk(dir).filter((f) => path.basename(f) in BRAND ||
        hashes.has(crypto.createHash("sha256").update(fs.readFileSync(f)).digest("hex"))).map((f) => path.relative(dir, f));
}

test("the gate itself: catches names, contents and loose attribution lines; allows the attribution line", () => {
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "cove-gate-"));
    try {
        fs.mkdirSync(path.join(tmp, "a"));
        fs.writeFileSync(path.join(tmp, "a", "ok.bs"), `' ${ATTRIBUTION}, commit ${UPSTREAM_COMMIT}\nsub x()\nend sub\n`);
        fs.writeFileSync(path.join(tmp, "a", "ok.xml"), `<!-- ${ATTRIBUTION} -->\n<component name="X" />\n`);
        fs.writeFileSync(path.join(tmp, "a", "bad.bs"), `sub x()\n    t = "SILO"\nend sub\n`);
        fs.writeFileSync(path.join(tmp, "a", "loose.bs"), `' ${ATTRIBUTION}: the Silo wordmark\n`);
        fs.writeFileSync(path.join(tmp, "a", "code.bs"), `x = 1 ' ${ATTRIBUTION}\n`);
        fs.writeFileSync(path.join(tmp, "a", "siloLogo.png"), "png");
        assert.deepEqual(siloHits(tmp).map((h) => h[0]).sort(), ["a/bad.bs:2", "a/code.bs:1", "a/loose.bs:1", "a/siloLogo.png"]);
        fs.writeFileSync(path.join(tmp, "a", "wordmark.png"), "x");
        assert.deepEqual(brandHits(tmp), ["a/wordmark.png"]);
    } finally {
        fs.rmSync(tmp, { recursive: true, force: true });
    }
});

test("no 'silo' in src/ outside attribution comment lines", () => {
    assert.deepEqual(siloHits(path.join(ROOT, "src")), []);
});

test("no Silo brand image anywhere in the repository", () => {
    assert.deepEqual(brandHits(ROOT), []);
});

test("NOTICE documents the AGPL-3.0 source and the Inter fonts", () => {
    const notice = fs.readFileSync(path.join(ROOT, "NOTICE"), "utf8");
    assert.match(notice, /Silo Roku/);
    assert.match(notice, /github\.com\/Silo-Server\/silo-roku/);
    assert.match(notice, /AGPL-3\.0/);
    assert.ok(notice.includes(UPSTREAM_COMMIT), "NOTICE names the upstream commit");
    assert.ok(notice.includes(ATTRIBUTION), "NOTICE gives the attribution line ported files carry");
    assert.match(notice, /trademark/i);
    assert.match(notice, /Inter 4\.1/);
    assert.match(notice, /SIL Open Font License/);
    assert.match(notice, /src\/fonts\/OFL\.txt/);
    assert.match(notice, /GPL-3\.0/);
});

test("README licence section: GPL-3.0 plus the AGPL-3.0 view-layer files, distributed with source", () => {
    const readme = fs.readFileSync(path.join(ROOT, "README.md"), "utf8");
    const m = /^## License\n([\s\S]*?)(?=^## |(?![\s\S]))/m.exec(readme);
    assert.ok(m, "README has a License section");
    const section = m[1];
    assert.match(section, /GPL-3\.0/);
    assert.match(section, /AGPL-3\.0/);
    assert.match(section, /Silo Roku/);
    assert.match(section, /source/i);
    assert.match(section, /NOTICE/);
    assert.match(section, /OFL|Open Font License/);
});

test("LICENSE keeps the GPL-3.0 text", () => {
    const lic = fs.readFileSync(path.join(ROOT, "LICENSE"), "utf8");
    assert.match(lic, /GNU GENERAL PUBLIC LICENSE\s+Version 3, 29 June 2007/);
    assert.doesNotMatch(lic.slice(0, 200), /AFFERO/);
});
