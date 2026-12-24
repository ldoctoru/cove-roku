// (Instant Resume) MainScene's deployed suspend / resume handlers (customSuspend, customResume, resumeHome,
// settingsClosed, pop, stopPlayers, dropTop, ...) in a test scene (tests/brs/resume-scene.brs) with stand-in pages:
// Each launch closes old pages before a fresh link. Screensaver wake and profile gates stay in place.
// The second test adds the Play key, season card, deep link and PIN subs, MainScene's real PinFlow and Home's
// deployed * menu with the real Picker: what was asked for before leaving for the Roku home screen is retired.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runSceneHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");

const resumeNames = ["focusTopBar", "barCurrent", "customSuspend", "customResume", "pop", "restoreCaller", "barTopIsTab", "stopPlayers", "dropTop", "top", "topIs", "closeDialog", "endLockPass", "stopNextAsk", "nowSecs"];
const resumeOptional = ["resumeHome", "settingsClosed", "retireForHome", "homeIsBase", "releasePicBuffers", "setPicGate"];

function resumeScene(iface, names) {
    return {
        name: "ResumeTestScene", extends: "Scene", stub: "resume-scene.brs",
        iface: iface + '<function name="setup" /><function name="nodes" /><function name="openDialog" />'
            + '<function name="suspend" /><function name="resume" /><function name="back" /><function name="probe" />'
            + '<function name="playKey" /><function name="openSeason" /><function name="answer" /><function name="askPinFor" />'
            + '<function name="pinTimer" /><function name="pinQueued" />',
        parts: [{ component: "components/MainScene.brs", names: resumeNames.concat(names), optional: resumeOptional }],
    };
}

test("fresh Home focuses its tab before loading content or handling links", () => {
    const scene = fs.readFileSync(path.join(root, "build/staging/components/MainScene.brs"), "utf8");
    const launch = scene.match(/^sub showHome\([\s\S]*?^end sub/m)[0];
    assert.match(launch, /reset\(h\)[\s\S]*focusTopBar\(\)\s+h.server = server/);
});

test("MainScene.xml wires the Instant Resume handlers; the manifest asks for Instant Resume", () => {
    const x = fs.readFileSync(path.join(root, "build/staging/components/MainScene.xml"), "utf8");
    assert.match(x, /<customization suspendhandler="customSuspend" \/>/);
    assert.match(x, /<customization resumehandler="customResume" \/>/);
    assert.match(fs.readFileSync(path.join(root, "build/staging/manifest"), "utf8"), /^sdk_instant_resume=1$/m);
});

test("Instant Resume: back from the Roku home screen on Home; missing and unknown reasons reset Home, links open over Home, screensaver and sign-in unchanged; Settings' close effects kept", async (t) => {
    const r = await runSceneHarness(t, {
        main: "resume-home.brs",
        nodes: ["components/profiles/PinFlow"],
        components: [resumeScene('<field id="deepLink" type="assocarray" />', ["onPinResult", "runAct"])],
    });
    assert.equal(r.cases, 10);
    assert.ok(r.checks >= 78, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("Instant Resume: Play key, season, deep link and PIN steps from before the Roku home screen are retired (also queued); fresh ones, a new launch link (a malformed one still lands on Home), the screensaver and Who's watching? kept; Home's * menu closed", async (t) => {
    const r = await runSceneHarness(t, {
        main: "resume-retire.brs",
        nodes: ["components/profiles/PinFlow", "components/common/Picker"],
        components: [
            resumeScene('<field id="deepLink" type="assocarray" alwaysNotify="true" onChange="onDeepLink" />', [
                "playFromCard", "quickCurrent", "quickFailed", "onQuickItem", "quickRated", "quickStart", "onQuickList", "dispatchResponse",
                "openItem", "nextReqId", "isTopScreen", "onDeepLink", "openDeepLink", "onDeepLinkItem", "holdLink", "askPin", "onPinResult", "runAct"]),
            {
                name: "HomeMenuTestScreen", stub: "home-menu-screen.brs",
                iface: '<field id="screenId" type="string" value="home" />'
                    + ["suspended", "reload", "released", "stopNow"].map((f) => `<field id="${f}" type="boolean" />`).join("")
                    + '<field id="dismissMenus" type="boolean" alwaysNotify="true" onChange="onDismissMenus" />'
                    + '<function name="openMenu" /><function name="menuProbe" />',
                parts: [{
                    component: "components/home/HomeScreen.brs",
                    names: ["itemMenu", "closeItemMenu", "restoreFocus", "onFocusChanged", "isFolderKind", "isUpcomingCard", "clockText"],
                    optional: ["onDismissMenus"],
                }],
            },
            // (the interpreter has no LabelList: a stand-in with the fields the real Picker sets)
            {
                name: "LabelList", stub: "labellist-stub.brs",
                iface: ["itemSelected:integer", "itemFocused:integer", "jumpToItem:integer", "numRows:integer", "itemSize:array", "itemSpacing:array",
                    "content:node", "font:node", "focusedFont:node", "focusBitmapUri:string", "color:string", "focusedColor:string"]
                    .map((f) => `<field id="${f.split(":")[0]}" type="${f.split(":")[1]}" />`).join(""),
            },
        ],
    });
    assert.equal(r.cases, 11);
    assert.ok(r.checks >= 71, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
