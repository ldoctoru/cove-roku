// (review19 PR9) Settings in the monochrome look, its async replies and its registry, run on the deployed build
// (build/staging) through the component harness with real SceneGraph nodes:
// - the registry and labels before / after (tests/brs/set-registry.brs): every tab and sub-list's rows (kind, id,
//   label, value, default, choices, switch state) and what applying each choice value and switch state writes, the
//   same as the snapshot taken at df85a52 (tests/scripts/settings-registry.json): only the Graphite swatch differs;
// - the async replies (tests/brs/set-async.brs, on every deployed SettingsScreen / SettingsPages sub): the libraries
//   asked for twice with the first answering late, a failure keeping the focus on its row, the error kept through
//   tab moves and late answers until Try Again, a replaced admin check, the Bazarr test left by Back, by a tab
//   switch and replaced by a second one;
// - a Home reset (tests/brs/set-release.brs): released drops every answer still out and every PIN result;
// - the look (tests/brs/set-look.brs): each of the nine tabs (PR2 UiTab, the PR2 Settings row), the tab row's keys,
//   a switch (PR2 UiToggle) and a choice (its 22 px panel) saved at once with the focus kept, Background applied at
//   once, a long name's label and value apart, the empty Libraries tab;
// - Manage Server (tests/brs/set-admin.brs) and Diagnostics (tests/brs/set-diag.brs): late rounds, unasked log
//   copies and released pages change nothing;
// plus the XML / .bs pairing, the markup and option A (no ported code, no reference name, monochrome, no scaling).
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runSceneHarness } = require("./component-harness");
const { settingsSnapshot, SNAPSHOT } = require("./settings-snapshot");

const root = path.resolve(__dirname, "../..");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");
const staged = (p) => fs.readFileSync(path.join(root, "build/staging", p), "utf8");
const noComments = (x) => x.replace(/<!--[\s\S]*?-->/g, "");
const field = (spec) => spec.map((f) => {
    const [id, type, extra] = f.split(":");
    return `<field id="${id}" type="${type}"${extra ? " " + extra : ""} />`;
}).join("");
const fns = (names) => names.map((n) => `<function name="${n}" />`).join("");

// Every sub / function of a deployed component
const allNames = (component) => [...staged(component).matchAll(/^(?:sub|function) (\w+)\(/gm)].map((m) => m[1]);
// The inside of a deployed XML element (<interface>, <children>)
const inner = (xml, tag) => {
    const m = new RegExp(`<${tag}>([\\s\\S]*?)</${tag}>`).exec(noComments(xml));
    return m ? m[1] : "";
};

// The Settings page with every deployed SettingsScreen / SettingsPages sub, in the deployed XML's interface and
// children, and its stand-ins
function screenComponents() {
    const xml = staged("components/settings/SettingsScreen.xml");
    return [
        { name: "SetGlobal", stub: "set-standin.brs", iface: "" },
        { name: "PinFlow", stub: "set-standin.brs", iface: field(["request:assocarray:alwaysNotify=\"true\"", "result:assocarray:alwaysNotify=\"true\"", "focusBack:node", "retire:boolean:alwaysNotify=\"true\"", "notices:integer", "asks:integer", "retired:boolean"]) },
        { name: "DiagnosticsScreen", stub: "set-standin.brs", iface: field(["server:assocarray", "closed:boolean:alwaysNotify=\"true\"", "released:boolean"]) },
        { name: "ApiTask", stub: "find-task.brs", iface: field(["request:assocarray", "response:assocarray", "control:string"]) },
        { name: "MissingArtTask", stub: "find-task.brs", iface: field(["server:assocarray", "mode:string", "result:assocarray", "control:string"]) },
        { name: "BazarrTask", stub: "find-task.brs", iface: field(["request:assocarray", "response:assocarray", "control:string"]) },
        {
            name: "SetScreen", stub: "set-screen-page.brs",
            iface: inner(xml, "interface") + fns(["prime", "open", "answerViews", "answerAdmin", "answerBazarr", "go", "focusKey", "press", "pinDone", "release", "openDiag", "probe", "look", "saved"]),
            children: inner(xml, "children"),
            parts: [
                { component: "components/settings/SettingsScreen.brs", names: allNames("components/settings/SettingsScreen.brs") },
                { component: "components/settings/SettingsPages.brs", names: allNames("components/settings/SettingsPages.brs") },
            ],
        },
    ];
}

const uiNodes = ["components/ui/UiToggle", "components/ui/UiTab"];

test("settings registry and labels: every tab, row, default, choice and written value as at df85a52 except Graphite, updated navigation help and the audio settings", async (t) => {
    const base = JSON.parse(fs.readFileSync(SNAPSHOT, "utf8"));
    assert.equal(base.base, "df85a52", "the snapshot was taken before the restyle");
    // Keep the historical snapshot intact and require the new swatch under the saved ID.
    const general = base.snap["page:general"];
    general.lines.splice(2, 0, "choice|uiTheme|Theme|Monochrome|mono||false||mono=Monochrome,navy=Navy||");
    base.snap["apply:general"].lines.unshift(...["mono", "navy"].map(value =>
        `uiTheme=${value} -> Cove/uiTheme=<none>>${value} ; theme true ; action  ; `));
    general.lines = general.lines.map(line => line.replace("forest=Forest#0x0A1F14FF", "forest=Graphite#0x303030FF"));
    const home = base.snap["page:home"].lines;
    const banner = home.findIndex(line => line.startsWith("note||Which titles the banner"));
    assert.ok(banner >= 0);
    home[banner] = "note||Press * on a Home card and choose Browse Banners to explore these titles. From Home Rows follows the focused first-row card.||||false||||";
    home.splice(banner + 1, 0, "note||Press * on Home and choose Customize Home for a preview, poster density and rotation. Recently Added follows imports. Recently Released follows premieres.||||false||||");
    const remote = base.snap["page:remote"].lines;
    const first = remote.indexOf("head||Home||||false||||") + 1;
    assert.ok(first > 0);
    remote.splice(first, 6,
        "keys||OK||||false|||On a card: its details page. On the active tab: enter the page.|",
        "keys||Play||||false|||Play or resume the focused card.|",
        "keys||Up||||false|||From the first row to Play, then the selected tab.|",
        "keys||Down||||false|||From the Home tab to Play, then your rows. Without a banner, straight to your rows.|",
        "keys||Back||||false|||Close a menu or Search. On the bar, return to Home. Back on the Home tab exits.|",
        "keys||*||||false|||On a card: play, change Favorites or Browse Banners. No shortcut on the bar.|");
    remote[first + 9] = remote[first + 9].replace("Down from the top bar reaches the tabs (from Home's rows: Up from the buttons)", "press Down on the bar and choose a library for its tabs");
    remote[first + 10] = "keys||*||||false|||Movies and Series cards: item actions. Choose Library Options for Shuffle, Sort, Filters and More, or the tabs on Recommended. Elsewhere in libraries and Recently Added: the buttons. New: Mark All as Read. Series page: options for the selected episode|";
    const settings = remote.indexOf("head||In Settings||||false||||");
    assert.ok(settings >= 0);
    remote.splice(settings + 1, 0, "keys||Up / Down||||false|||On the overview, choose a category. Press OK or Right to open it.|");
    remote[settings + 6] = "keys||Back||||false|||Close a list or sub-list first. From a category or tabs, return to the overview. From the overview, close Settings.|";
    // The audio settings: the saved values of audioChannels stay, its row has plain names; three new keys
    const play = base.snap["page:playback"].lines;
    assert.equal(play[0], "note||These settings are for every profile on this Roku.||||false||||");
    play[0] = "note||Prefer Native Stereo Track is for Ann. The other settings are for every profile on this Roku.||||false||||";
    const audioAt = play.findIndex((line) => line.startsWith("choice|audioChannels|"));
    assert.ok(audioAt > 0);
    play.splice(audioAt, 1,
        "choice|audioChannels|Audio Output|Auto|auto||false||auto=Auto,2=Stereo 2.0,6=Surround 5.1,8=Surround 7.1||",
        "note||Auto keeps the track's own channels. The others are the most Cove asks for: a track with fewer channels stays as it is. Choose Stereo 2.0 for TV speakers or a stereo soundbar when voices are too quiet.||||false||||",
        "choice|stereoProcessing|Stereo Processing|Auto|auto||false||auto=Auto,device=Prefer Device,server=Prefer Server||",
        "note||Who mixes surround down to stereo. Auto: the server when Audio Output is Stereo 2.0. Prefer Device: the Roku or your TV / soundbar, from the original track. Prefer Server: the server always sends stereo, also with Audio Output on Auto. The video isn't converted for this.||||false||||",
        "switch|nativeStereo|Prefer Native Stereo Track|||false|false||||",
        "note||When stereo is played, starts a file's own stereo track in the same language, if it has one (never a commentary). A track you pick stays. This switch is for this profile only.||||false||||");
    const audioNote = play.findIndex((line) => line.startsWith("note||Stereo makes the server mix"));
    play[audioNote] = play[audioNote].replace("Stereo makes the server mix surround tracks down to 2 channels.", "Audio Compatibility Fallback: when the Roku can't decode a track, the server converts only the audio, then to plain stereo, before the video is converted too.");
    play.splice(audioNote, 0, "switch|audioFallback|Audio Compatibility Fallback|||true|false||||");
    const written = (key, to, stored = key) => `${key}=${to} -> Cove/${stored}=<none>>${to} ; theme false ; action  ; `;
    const saves = base.snap["apply:playback"].lines;
    saves.splice(saves.indexOf(written("audioChannels", "8")) + 1, 0,
        ...["auto", "device", "server"].map((v) => written("stereoProcessing", v)),
        ...["on", "off"].map((v) => written("nativeStereo", v, "nativeStereo@u1")));
    saves.splice(saves.indexOf(written("dtsPassthrough", "off")) + 1, 0, ...["on", "off"].map((v) => written("audioFallback", v)));
    const { snap, cases } = await settingsSnapshot(t);
    assert.equal(cases, 1);
    assert.deepEqual(Object.keys(snap).sort(), Object.keys(base.snap).sort(), "the same tabs and pages");
    assert.deepEqual(snap.tabs.lines, ["general|General|general", "home|Home|home", "libraries|Libraries|libraries", "subtitles|Subtitles|subtitles",
        "playback|Playback|playback", "connect|Connect|servers", "profiles|Profiles|profiles", "remote|Remote|remote", "about|About|about"], "the nine tabs, in order");
    let rows = 0, writes = 0;
    for (const what of Object.keys(base.snap)) {
        assert.deepEqual(snap[what], base.snap[what], `${what}: unchanged`);
        if (what.startsWith("apply:")) writes += base.snap[what].lines.length; else rows += base.snap[what].lines.length;
    }
    assert.ok(rows >= 280, `rows compared: ${rows}`);
    assert.ok(writes >= 150, `applied values compared: ${writes}`);
    t.diagnostic(`${rows} rows and ${writes} applied values unchanged`);
});

test("settings async replies: late, replaced and left answers; errors kept until Try Again; focus through failures", async (t) => {
    const r = await runSceneHarness(t, { main: "set-async.brs", nodes: uiNodes, components: screenComponents() });
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 52, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (the device's text widths: about 0.55 em a character)
const measure = (text, size) => Math.round(text.length * size * 0.55);

test("settings look: the nine tabs, focus, keys, switch and choice saved at once, long labels, empty", async (t) => {
    const r = await runSceneHarness(t, { main: "set-look.brs", nodes: uiNodes, components: screenComponents(), measure });
    assert.equal(r.cases, 7);
    assert.ok(r.checks >= 250, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("settings, diagnostics and admin components: XML / .bs pairs named as their files; the pure rules in SettingsLook", () => {
    for (const dir of ["src/components/settings", "src/components/admin"]) {
        const files = fs.readdirSync(path.join(root, dir));
        const xmls = files.filter((f) => f.endsWith(".xml")).map((f) => f.slice(0, -4)).sort();
        const bss = files.filter((f) => f.endsWith(".bs")).map((f) => f.slice(0, -3)).filter((n) => n !== "SettingsPages").sort();
        assert.deepEqual(bss, xmls, `${dir}: one .bs per XML (SettingsPages is SettingsScreen's second script)`);
        for (const n of xmls) {
            const x = read(`${dir}/${n}.xml`);
            assert.match(x, new RegExp(`<component name="${n}" extends="Group">`), `${n}: component name`);
            assert.match(x, new RegExp(`<script type="text/brightscript" uri="${n}.bs" />`), `${n}: its script`);
        }
    }
    assert.match(read("src/components/settings/SettingsScreen.xml"), /<script type="text\/brightscript" uri="SettingsPages\.bs" \/>/, "SettingsPages kept with the screen");
    for (const f of ["src/components/settings/SettingsScreen.bs", "src/components/settings/DiagnosticsScreen.bs", "src/components/admin/AdminList.bs"]) {
        assert.match(read(f), /import "pkg:\/source\/SettingsLook\.bs"/, `${f}: SettingsLook`);
    }
});

test("settings markup: released wired, the tab row and the panel, the kept controls", () => {
    const xml = noComments(read("src/components/settings/SettingsScreen.xml"));
    assert.match(xml, /<field id="released" type="boolean" onChange="onReleased" \/>/, "Settings told when it leaves the stack");
    assert.match(noComments(read("src/components/admin/ServerAdminScreen.xml")), /<field id="released" type="boolean" onChange="onReleased" \/>/, "Manage Server too");
    assert.match(noComments(read("src/components/settings/DiagnosticsScreen.xml")), /<field id="released" type="boolean" onChange="onDiagReleased" \/>/, "Diagnostics kept");
    assert.match(xml, /<Group id="tabs" translation="\[0,64\]" \/>/);
    assert.match(xml, /<Poster id="popPanel" uri="pkg:\/images\/ui\/switch_track\.9\.png"/, "the choice list on the white r22 panel");
    assert.match(xml, /<Group id="keys" focusable="true" \/>/, "one focus holder, keys as before");
    assert.match(xml, /<Timer id="kbTimer" duration="0\.4" repeat="false" \/>/, "the keyboard's focus timer kept");
    const bs = read("src/components/settings/SettingsScreen.bs");
    assert.match(bs, /createChild\("UiTab"\)/, "the tabs are the PR2 UiTab");
    assert.match(bs, /createChild\("UiToggle"\)/, "the switches are the PR2 UiToggle");
    assert.match(read("src/source/SettingsLook.bs"), /UiKit\.settingsPaint\(/, "the PR2 Settings row colours");
    // (MainScene: no Settings-specific change; detachScreen sets released on any page with the field)
    assert.match(read("src/components/MainScene.bs"), /if s\.hasField\("released"\) and s\.released <> true then s\.released = true/);
});

test("settings, diagnostics and admin: monochrome, nothing scaled, option A (no ported code, no reference name)", () => {
    const files = ["src/components/settings/SettingsScreen.xml", "src/components/settings/SettingsScreen.bs", "src/components/settings/SettingsPages.bs",
        "src/components/settings/DiagnosticsScreen.xml", "src/components/settings/DiagnosticsScreen.bs", "src/components/admin/AdminList.xml",
        "src/components/admin/AdminList.bs", "src/components/admin/ServerAdminScreen.xml", "src/components/admin/ServerAdminScreen.bs", "src/source/SettingsLook.bs"];
    for (const f of files) {
        const x = read(f);
        assert.doesNotMatch(x, /52B54B|30D158/i, `${f}: no green`);
        assert.doesNotMatch(noComments(x), /\.scale\s*=|scale="/, `${f}: nothing scales`);
        assert.doesNotMatch(x, /silo/i, `${f}: no reference name`);
        assert.doesNotMatch(x, /Adapted from|AGPL/i, `${f}: option A, nothing ported`);
    }
    for (const f of ["src/components/admin/AdminList.bs", "src/components/settings/DiagnosticsScreen.bs"]) {
        assert.doesNotMatch(read(f), /font:(Medium|Bold)SystemFontFile|set_r12\.9\.png/, `${f}: Inter and the r18 row, not the v1.5 fonts and r12 fill`);
    }
    // (Settings: Inter everywhere but the Subtitles preview, which draws the player's own subtitle font)
    const set = read("src/components/settings/SettingsScreen.bs");
    assert.doesNotMatch(set, /set_r12\.9\.png|font:BoldSystemFontFile/, "Settings: the r18 row, no bold system font");
    assert.equal((set.match(/SystemFontFile/g) || []).length, 1, "the system font only for the Subtitles preview (previewFont)");
    assert.equal((set.match(/previewFont\(/g) || []).length, 2, "previewFont: its definition and drawPreview");
});

// A deployed page with every one of its subs, in its deployed XML's interface and children
// (skip: subs the stub stands in for)
function deployedPage(name, component, stub, funcs, skip = []) {
    const xml = staged(`${component}.xml`);
    const names = allNames(`${component}.brs`).filter((n) => !skip.includes(n));
    return { name, stub, iface: inner(xml, "interface") + fns(funcs), children: inner(xml, "children"), parts: [{ component: `${component}.brs`, names }] };
}

test("manage server replies: a first round answering after the second changes nothing; released draws nothing", async (t) => {
    const r = await runSceneHarness(t, {
        main: "set-admin.brs",
        nodes: ["components/admin/AdminList"],
        components: [
            { name: "SetGlobal", stub: "set-standin.brs", iface: "" },
            { name: "ApiTask", stub: "find-task.brs", iface: field(["request:assocarray", "response:assocarray", "control:string"]) },
            deployedPage("SetAdmin", "components/admin/ServerAdminScreen", "set-admin-page.brs", ["opened", "reload", "answer", "release", "sa_probe"]),
        ],
    });
    assert.equal(r.cases, 2);
    assert.ok(r.checks >= 12, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("diagnostics log copy: the asked one shown, unasked and late ones dropped", async (t) => {
    const r = await runSceneHarness(t, {
        main: "set-diag.brs",
        components: [
            { name: "SetGlobal", stub: "set-standin.brs", iface: field(["logs:boolean"]) + fns(["deliverLog"]) },
            deployedPage("SetDiag", "components/settings/DiagnosticsScreen", "set-diag-page.brs", ["press", "release", "sd_probe"], ["memoryText"]),
        ],
    });
    assert.equal(r.cases, 2);
    assert.ok(r.checks >= 11, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("settings on a Home reset: released drops every answer still out and every PIN result", async (t) => {
    const r = await runSceneHarness(t, { main: "set-release.brs", nodes: uiNodes, components: screenComponents() });
    assert.equal(r.cases, 1);
    assert.ok(r.checks >= 13, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("watch activity and notices reject obsolete replies for the same item and profile", async (t) => {
    // The interpreter lacks RowList. Use the same focusable Group as the shell navigation tests.
    const notices = deployedPage("SetNotices", "components/notices/NoticesScreen", "set-related-page.brs", ["noticeProbe"]);
    notices.children = notices.children.replace(/<RowList[\s\S]*?<\/RowList>/, '<TestRows id="rows" />');
    const r = await runSceneHarness(t, {
        main: "set-related.brs",
        nodes: ["components/admin/AdminList", "components/ui/UiSettingsRow", "components/ui/UiToggle", "components/common/ErrorPanel", "components/common/StatusPanel"],
        components: [
            { name: "BusySpinner", stub: "busy-spinner.brs", iface: field(["poster:node", "control:string", "spinInterval:float"]) },
            { name: "SetGlobal", stub: "set-standin.brs", iface: "" },
            { name: "AdminTask", stub: "find-task.brs", iface: field(["server:assocarray", "mode:string", "itemId:string", "result:assocarray", "control:string"]) },
            deployedPage("SetActivity", "components/admin/WatchActivityScreen", "set-related-page.brs", ["captureActivity"]),
            { name: "TestRows", stub: "find-task.brs", iface: field(["rowItemSelected:array", "rowItemFocused:array", "content:node"]) },
            notices,
        ],
    });
    assert.equal(r.cases, 2);
    assert.equal(r.checks, 9);
});
