// (review19 PR3) The top bar shell: UiTopBar + UiAvatarMenu are proper XML / BS pairs built from the PR2 pieces,
// MainScene shows them (the sidebar and the old NavBar are gone, with the Menu Style choice in Settings), the tab
// pages let Up and Back reach the scene, Home's content starts under the bar, and the deployed MainScene routing runs
// with the real bar and menu: every bar entry opens its page, Back there returns to the bar, Back on the bar is the
// app's usual exit, details / player / Settings keep their Back. (review19 PR6) Up from the top of a details or
// person page over Home summons the bar over it; Down / Back there give the page its focus back.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");
const exists = (p) => fs.existsSync(path.join(root, p));
const noComments = (x) => x.replace(/<!--[\s\S]*?-->/g, "").replace(/^\s*'.*$/gm, "");

function walk(dir) {
    return fs.readdirSync(path.join(root, dir), { withFileTypes: true }).flatMap((e) =>
        e.isDirectory() ? walk(path.join(dir, e.name)) : [path.join(dir, e.name)]);
}

test("UiTopBar and UiAvatarMenu: XML and .bs pairs with their interface", () => {
    for (const n of ["UiTopBar", "UiAvatarMenu"]) {
        assert.ok(exists(`src/components/ui/${n}.xml`), `${n}.xml`);
        assert.ok(exists(`src/components/ui/${n}.bs`), `${n}.bs`);
        const x = read(`src/components/ui/${n}.xml`);
        assert.match(x, new RegExp(`<component name="${n}" extends="Group">`));
        assert.match(x, new RegExp(`<script type="text/brightscript" uri="${n}.bs" />`));
        assert.match(x, /<function name="handleKey" \/>/);
        assert.match(x, /<field id="chosen" type="assocarray" alwaysNotify="true" \/>/);
        assert.match(x, /<field id="controlWidth" type="integer"/);
        assert.match(x, /<field id="controlHeight" type="integer"/);
        assert.match(read(`src/components/ui/${n}.bs`), /^function handleKey\(key as string\) as boolean$/m);
    }
    const bar = read("src/components/ui/UiTopBar.xml");
    for (const f of ["items", "current", "cursor", "dimmed", "focused"]) assert.match(bar, new RegExp(`<field id="${f}" `), `UiTopBar.${f}`);
    assert.match(bar, /<function name="paintState" \/>/);
    const menu = read("src/components/ui/UiAvatarMenu.xml");
    for (const f of ["items", "title", "subtitle", "index", "focused"]) assert.match(menu, new RegExp(`<field id="${f}" `), `UiAvatarMenu.${f}`);
    const barBs = read("src/components/ui/UiTopBar.bs");
    assert.match(barBs, /createChild\("UiTab"\)/, "tabs are PR2 UiTab");
    assert.match(barBs, /createChild\("UiPill"\)/, "the Search circle is a PR2 UiPill");
    assert.match(barBs, /ShellNav\.avatarBounds\(/, "avatar bounds");
    assert.match(barBs, /Theme\.monoFont\(/, "Inter");
    assert.match(barBs, /"Cove"/, "plain Cove wordmark");
    assert.doesNotMatch(read("src/components/ui/UiTopBar.xml") + barBs, /logo|wordmark\.png|brand/i, "no brand art");
});

test("MainScene hosts the bar and the menu; the sidebar and the old top bar are gone", () => {
    const scene = noComments(read("src/components/MainScene.xml"));
    assert.match(scene, /<UiTopBar id="topBar" visible="false" \/>/);
    assert.match(scene, /<UiAvatarMenu id="avatarMenu" visible="false" \/>/);
    assert.ok(scene.indexOf('id="topBar"') > scene.indexOf('id="screens"'), "the bar draws over the pages");
    assert.ok(scene.indexOf('id="avatarMenu"') > scene.indexOf('id="topBar"'), "the menu over the bar");
    for (const f of ["SideBar", "NavBar"]) {
        assert.ok(!exists(`src/components/home/${f}.xml`) && !exists(`src/components/home/${f}.bs`), `${f} removed`);
    }
    for (const f of walk("src")) {
        if (!/\.(xml|bs)$/.test(f)) continue;
        const src = noComments(read(f));
        assert.doesNotMatch(src, /<(SideBar|NavBar)\b|"(SideBar|NavBar)"/, `${f}: no sidebar / old top bar`);
        assert.doesNotMatch(src, /\b(sideNav|menuStyle|setMenuStyle|activePlace|topBarLabels)\b/, `${f}: no menu style`);
    }
    const home = noComments(read("src/components/home/HomeScreen.xml"));
    assert.doesNotMatch(home, /id="navs"|navFadeI/, "Home has no menu of its own");
});

test("Settings: no Menu Style, no sidebar list, column or switch; the bar's list and order stay", () => {
    const pages = noComments(read("src/components/settings/SettingsPages.bs"));
    assert.doesNotMatch(pages, /Menu Style|Top Bar Labels|navPlace:side|Show in Sidebar|"Sidebar"/);
    assert.match(pages, /navPlace:top/, "Settings → General → Top Bar list kept");
    assert.match(pages, /cols: \["Top Bar", "Home Row", "My Media"\]/, "Libraries table without the Sidebar column");
    assert.match(pages, /"nav:top:" \+ entryId, "Show in Top Bar"/);
    const screen = noComments(read("src/components/settings/SettingsScreen.bs"));
    assert.doesNotMatch(screen, /id = "navStyle"/);
    assert.match(screen, /id = "navOrderStart" or id = "navOrderDone"/, "Change Order kept");
});

test("tab pages: Up and Back from their top reach the scene; Home's content starts under the bar", () => {
    const lib = read("src/components/library/LibraryScreen.bs");
    const inBar = lib.match(/^function onKeyEvent[\s\S]*?\n    if m\.inBar\n([\s\S]*?)\n        return true\n    end if/m);
    assert.ok(inBar, "LibraryScreen's pill keys");
    assert.match(inBar[1], /else if key = "up" or key = "back"\n\s*return false/, "Up / Back on the filter pills go to the scene");
    const notices = read("src/components/notices/NoticesScreen.bs");
    assert.match(notices, /return key = "right"\n/, "the New page's button lets Up go to the scene");
    const home = read("src/components/home/HomeScreen.xml");
    const info = /<Group id="info" translation="\[(\d+),(\d+)\]"/.exec(home);
    assert.ok(info && Number(info[2]) >= 128, "Home's card details start under the bar (y >= 120 + 8)");
});

test("deployed MainScene routing with the real bar and menu: every entry, Back to the bar, menu actions", async (t) => {
    const r = await runHarness(t, {
        noHostObserve: true,
        component: "components/MainScene.brs",
        names: ["initTopBar", "syncTopBar", "barBlocked", "barTopIsTab", "topBarKey", "onKeyEvent", "focusTopBar",
            "leaveTopBar", "onTopBarChosen", "markBarPage", "forgetBarPage", "openAvatarMenu", "closeAvatarMenu",
            "onAvatarChosen", "top", "topIs", "restoreCaller", "cancelPreview", "onBarMovement", "onPreview", "chooseRoot", "resetContent", "barCurrent", "inStack", "dropTop", "detachScreen", "isTopScreen"],
        stub: "shell-bar-nav.brs",
        nodes: ["components/ui/UiTopBar", "components/ui/UiAvatarMenu", "components/ui/UiTab", "components/ui/UiPill",
            "components/details/DetailsMenu"],
    });
    assert.equal(r.cases, 14);
    assert.ok(r.checks >= 316, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
