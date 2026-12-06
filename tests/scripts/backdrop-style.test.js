const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");

const root = path.join(__dirname, "../..");

test("Home banner routes its artwork through the Blur request and overlay", () => {
    const home = path.join(root, "src/components/home/HomeScreen");
    const script = fs.readFileSync(home + ".bs", "utf8");
    const layout = fs.readFileSync(home + ".xml", "utf8");
    const hero = script.match(/sub showHero\([\s\S]*?end sub/)[0];
    const request = script.match(/sub showBackdrop\([\s\S]*?end sub/)[0];
    const sync = script.match(/function syncBackdropStyle\([\s\S]*?end function/)[0];

    assert.match(hero, /showBackdrop\(it\.backdrop\)/);
    assert.match(request, /uri = Backdrop\.request\(sourceUrl, m\.global\.backdropStyle\)[\s\S]*?back\.uri = uri/);
    assert.match(sync, /for each p in \[m\.bdA, m\.bdB\][\s\S]*?Backdrop\.sizePoster\(p, style\)/);
    assert.match(sync, /findNode\("blurOverlay"\)\.visible = style = "blur"/);
    assert.match(layout, /id="bdB"[^>]+\/>\s*<Poster id="blurOverlay"[^>]+visible="false"[^>]+\/>[\s\S]*?id="hero"/);
});
