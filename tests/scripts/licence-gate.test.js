// node --test tests/scripts
// Licence and trademark gate for the monochrome tvOS-style look (review19 build plan section 1). The look follows
// the design spec of Silo Roku (Silo-Server/silo-roku, AGPL-3.0); view files adapted from it later stay AGPL-3.0.
// The Silo name, logo and wordmark are trademarks and are not licensed, so:
// - no "silo" (any case) in src/ (file contents or names), except ATTRIBUTION inside a real comment: a standalone
//   ' or REM line in .bs/.brs, or a standalone XML comment line (possibly in a multiline comment, never CDATA, a
//   processing instruction or a line shared with markup) in .xml without a DTD;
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

const BS_COMMENT_LINE = /^\s*('|rem(\s|$))/i;
const XML_SECTIONS = [["<!--", "-->"], ["<![CDATA[", "]]>"], ["<?", "?>"]];
const XML_BODY = 1, XML_DELIM = 2;

// Per offset: XML_BODY inside an XML comment body, XML_DELIM on its <!-- and --> delimiters, 0 for live text.
// CDATA sections and processing instructions are skipped, not exempt. An unterminated section stops the scan, so
// nothing after it counts as comment. A <!DOCTYPE outside those sections returns null: a DTD can carry
// comment-shaped text in quoted values, so a file with one gets no exemption at all.
function xmlCommentMask(text) {
    const mask = new Uint8Array(text.length);
    for (let i = 0; i < text.length;) {
        if (text.slice(i, i + 9).toUpperCase() === "<!DOCTYPE") return null;
        const sec = XML_SECTIONS.find(([open]) => text.startsWith(open, i));
        if (!sec) { i++; continue; }
        const start = i + sec[0].length, end = text.indexOf(sec[1], start);
        if (end < 0) break;
        if (sec[0] === "<!--") {
            mask.fill(XML_DELIM, i, start);
            mask.fill(XML_BODY, start, end);
            mask.fill(XML_DELIM, end, end + sec[1].length);
        }
        i = end + sec[1].length;
    }
    return mask;
}

// True when the ATTRIBUTION at line offset k sits in an XML comment body and the line has nothing else but
// whitespace and comment (a standalone comment line, or a line of a multiline comment).
function xmlStandaloneComment(mask, lineStart, line, k) {
    if (!mask) return false;
    for (let j = 0; j < line.length; j++) {
        const m = mask[lineStart + j];
        if (j >= k && j < k + ATTRIBUTION.length ? m !== XML_BODY : m === 0 && /\S/.test(line[j])) return false;
    }
    return true;
}

// The "silo" hits in a tree: [relative path:line, text] for contents, [relative path, "file name"] for names.
// One ATTRIBUTION per line is exempt, and only on a standalone XML comment line (.xml without a DTD) or a standalone
// ' / REM line (.bs, .brs).
function siloHits(dir) {
    const hits = [];
    for (const file of walk(dir)) {
        const rel = path.relative(dir, file), ext = path.extname(file).toLowerCase();
        if (/silo/i.test(rel)) hits.push([rel, "file name"]);
        if (BINARY.has(ext)) continue;
        const text = fs.readFileSync(file, "utf8");
        const mask = ext === ".xml" ? xmlCommentMask(text) : null;
        let offset = 0;
        text.split("\n").forEach((raw, i) => {
            const lineStart = offset;
            offset += raw.length + 1;
            const line = raw.replace(/\r$/, "");
            if (!/silo/i.test(line)) return;
            const k = line.indexOf(ATTRIBUTION);
            const inComment = k >= 0 && (ext === ".xml" ? xmlStandaloneComment(mask, lineStart, line, k)
                : (ext === ".bs" || ext === ".brs") && BS_COMMENT_LINE.test(line));
            const rest = inComment ? line.slice(0, k) + line.slice(k + ATTRIBUTION.length) : line;
            if (/silo/i.test(rest)) hits.push([`${rel}:${i + 1}`, line.trim()]);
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

test("the gate itself: exempts the attribution only inside real comments of the file's own syntax", () => {
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "cove-gate-"));
    const put = (name, body) => fs.writeFileSync(path.join(tmp, name), body);
    try {
        put("ok.brs", `REM ${ATTRIBUTION}\nsub x()\nend sub\n`);
        put("multi.xml", `<component name="X">\n<!--\n    ${ATTRIBUTION}\n    commit ${UPSTREAM_COMMIT}\n-->\n</component>\n`);
        put("multiLoose.xml", `<!--\n    ${ATTRIBUTION}\n    the Silo wordmark\n-->\n`);
        put("mixed.xml", `<!-- provenance --> <Label text="${ATTRIBUTION}" />\n`);
        put("node.xml", `<Label>\n# ${ATTRIBUTION}\n</Label>\n`);
        put("cdata.xml", `<script type="text/brightscript"><![CDATA[\n<!-- ${ATTRIBUTION} -->\n]]></script>\n`);
        put("pi.xml", `<?note <!-- ${ATTRIBUTION} --> ?>\n`);
        put("fakeXml.bs", `<!-- ${ATTRIBUTION} -->\n`);
        put("fakeSlash.bs", `// ${ATTRIBUTION}\n`);
        put("fakeApos.xml", `' ${ATTRIBUTION}\n`);
        put("fakeHash.json", `# ${ATTRIBUTION}\n`);
        put("fakeXml.md", `<!-- ${ATTRIBUTION} -->\n`);
        assert.deepEqual(siloHits(tmp).map((h) => h[0]).sort(), ["cdata.xml:2", "fakeApos.xml:1", "fakeHash.json:1",
            "fakeSlash.bs:1", "fakeXml.bs:1", "fakeXml.md:1", "mixed.xml:1", "multiLoose.xml:3", "node.xml:2", "pi.xml:1"]);
    } finally {
        fs.rmSync(tmp, { recursive: true, force: true });
    }
});

test("the gate itself: XML with a DTD gets no exemption; XML comments count only on standalone lines", () => {
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "cove-gate-"));
    const put = (name, body) => fs.writeFileSync(path.join(tmp, name), body);
    try {
        put("dtdQuoted.xml", `<!DOCTYPE c [<!ENTITY e "<!-- ${ATTRIBUTION} -->">]>\n<c>&e;</c>\n`);
        put("dtdPlain.xml", `<!DOCTYPE c>\n<!-- ${ATTRIBUTION} -->\n<c />\n`);
        put("sameLineAfter.xml", `<!-- ${ATTRIBUTION} --> <component name="X" />\n`);
        put("sameLineBefore.xml", `<component name="X"><!-- ${ATTRIBUTION} -->\n</component>\n`);
        put("doctypeInComment.xml", `<!-- <!DOCTYPE c> ${ATTRIBUTION} -->\n<c />\n`);
        put("indented.xml", `<c>\n    <!-- ${ATTRIBUTION} -->\n</c>\n`);
        assert.deepEqual(siloHits(tmp).map((h) => h[0]).sort(), ["dtdPlain.xml:2", "dtdQuoted.xml:1",
            "sameLineAfter.xml:1", "sameLineBefore.xml:1"]);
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

test("no green status colours or legacy accent tokens anywhere in packaged source", () => {
    for (const file of walk(path.join(ROOT, "src")).filter(f => /\.(bs|brs|xml)$/i.test(f))) {
        assert.doesNotMatch(fs.readFileSync(file, "utf8"), /52B54B|30D158|32D74B|0A1F14|\.(?:onAccent|accent)\b/i, file);
    }
});
