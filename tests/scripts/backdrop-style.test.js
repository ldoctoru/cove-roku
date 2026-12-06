const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");

const src = path.join(__dirname, "../../src");

function read(relative) {
    return fs.readFileSync(path.join(src, relative), "utf8");
}

test("Home banner uses the same sharp and feathered layers as the Home backdrop", () => {
    const script = read("components/home/HomeScreen.bs");
    const hero = script.match(/sub showHero\([\s\S]*?end sub/)[0];
    const request = script.match(/sub showBackdrop\([\s\S]*?end sub/)[0];

    assert.match(hero, /showBackdrop\(it\.backdrop\)/);
    assert.match(request, /uri = Backdrop\.request\(sourceUrl, m\.global\.backdropStyle\)[\s\S]*?back\.uri = uri/);
    assert.match(script, /m\.front\.uri <> m\.wantBackdrop or m\.front\.loadStatus <> "ready"[\s\S]*?Backdrop\.showEdges\(m\.top, m\.front\.uri/);
});

for (const name of ["Home", "Library", "SeeAll", "Details"]) {
    test(`${name} layers a Blur-only edge mask between the original picture and the Dim scrims`, () => {
        const screen = `components/${name.toLowerCase()}/${name}Screen`;
        const layout = read(screen + ".xml");
        const script = read(screen + ".bs");
        const sharp = name === "Details" ? "backdrop" : "bdB";
        const scrim = ["Home", "Details"].includes(name) ? "scrimLeft" : "bdScrim";
        const layers = new RegExp(
            `<Poster id="${sharp}"[^>]+loadWidth="1280" loadHeight="720"[^>]+/>\\s*` +
            '<MaskGroup id="blurMask" visible="false" maskUri="pkg:/images/ui/backdrop_blur_overlay.png" maskSize="\\[1920,1080\\]">\\s*' +
            '<Poster id="blurEdge"[^>]+/>\\s*</MaskGroup>\\s*' +
            '<Poster id="blurFallback"[^>]+visible="false"[^>]+/>[\\s\\S]*?' +
            `<Poster id="${scrim}"`
        );
        assert.match(layout, layers);
        assert.match(script, /function syncBackdropStyle\([\s\S]*?Backdrop\.configureEdges\(m\.top, style\)/);
        assert.match(script, /loadStatus (?:=|<>) "ready"[\s\S]*?Backdrop\.showEdges\(m\.top, (m\.bdFront|m\.front|p)\.uri/);
    });
}

test("Edge artwork is released with covered screens and MaskGroup is enabled only for Blur on OpenGL", () => {
    const backdrop = read("source/Backdrop.bs");
    assert.match(backdrop, /mask\.visible = false\s+fallback\.visible = false[\s\S]*?if style <> "blur" then return[\s\S]*?mask\.visible = device\.GetGraphicsPlatform\(\) = "opengl"\s+fallback\.visible = not mask\.visible/);
    assert.match(backdrop, /if not mask\.visible then return\s+edge = screen\.findNode\("blurEdge"\)/);
    assert.match(read("components/MainScene.bs"), /function backdropNodeIds\(\)[^\n]*\n[^\n]*"blurEdge"/);
});
