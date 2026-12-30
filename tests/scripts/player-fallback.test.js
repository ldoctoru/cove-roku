// PLAYER-069 (and the player's side of PLAYER-068): the fallback chain and the error panel as behaviour. A page made of
// the deployed PlayerScreen subs, its deployed errorBox and the real ErrorPanel gets PlaybackInfo answers, Video
// errors and remote keys; every stream request and Stopped report is compared in order
// (tests/brs/player-fallback.brs). Test ids: docs/player-audit/12_TEST_PLAN.md.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runSceneHarness } = require("./component-harness");

const fields = (list) => list.map((f) => `<field id="${f.split(":")[0]}" type="${f.split(":")[1]}" />`).join("");

test("player: the fallback chain, its limits and the error panel's keys", async (t) => {
    const xml = fs.readFileSync(path.resolve(__dirname, "../../build/staging/components/player/PlayerScreen.xml"), "utf8");
    const errorBox = /<Group id="errorBox"[\s\S]*?<\/Group>/.exec(xml)[0];
    const r = await runSceneHarness(t, {
        main: "player-fallback.brs",
        nodes: ["components/common/ErrorPanel"],
        components: [
            // (the interpreter runs no Video and no Task: their fields only)
            {
                name: "VideoStub", extends: "Node", stub: "empty.brs",
                iface: fields(["state:string", "position:float", "duration:float", "errorMsg:string", "errorStr:string", "errorCode:integer",
                    "errorInfo:assocarray", "control:string", "content:node", "suppressCaptions:boolean", "availableAudioTracks:array", "audioTrack:string", "currentAudioTrack:string"]),
            },
            {
                name: "PlayTask", extends: "Node", stub: "player-fallback-task.brs",
                iface: fields(["server:assocarray", "itemId:string", "forceTranscode:boolean", "options:assocarray", "stream:assocarray",
                    "errorKind:string", "error:string", "state:string"]) + '<field id="control" type="string" onChange="onControl" />',
            },
            {
                name: "FallbackPage", stub: "player-fallback-page.brs", stubSources: ["Toasts.brs"],
                iface: '<field id="item" type="assocarray" /><field id="server" type="assocarray" />'
                    + ["setup", "answer", "output", "fallbackOff", "fail", "frame", "videoError", "restart", "lateAnswer", "look"].map((f) => `<function name="${f}" />`).join(""),
                children: '<VideoStub id="video" /><Group id="keys" focusable="true" />' + errorBox,
                parts: [{
                    component: "components/player/PlayerScreen.brs",
                    names: ["start", "planStartAudio", "audioFacts", "audioRulesNow", "audioStepKey", "audioFallback", "effectiveAudio", "switchAudioInPlace", "applyDeferredAudio", "startInMode", "startTitle", "playerCaps", "titleKey", "rememberMode", "resetSessionInfo",
                        "onPlayError", "onStream", "orphanPlayTask", "onOrphanStream", "onState", "onVideoError", "videoErrorText",
                        "errorFallback", "retryConverted", "restartAt", "cancelAudioCheck", "onWatchdog",
                        "showPlayError", "placeErrorBox", "recoveryCaps", "onErrorChoice", "retryFromPanel", "clearSubs", "clearSubText",
                        "report", "reportFailedStop", "stopEncoding", "stopEncodingFor", "encodingsPath", "isIntro",
                        "onKeyEvent", "focusPlayer", "close", "markIfWatched"],
                }],
            },
            { name: "FallbackScene", extends: "Scene", stub: "empty.brs", children: '<FallbackPage id="page" />' },
        ],
    });
    assert.equal(r.cases, 25);
    assert.ok(!r.stdout.includes("t0ken"), "no token in the log");
    t.diagnostic(`${r.checks} checks passed`);
});
