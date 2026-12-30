const assert = require("node:assert/strict");
const test = require("node:test");
const T = require("@rokucommunity/brs").types;
const { runHarness } = require("./component-harness");

// The interpreter has no roUrlTransfer: this one answers at once with the code named in the url ("http403" → 403) and
// an empty JSON object. Returns the urls asked. Removed after the test.
function answeringTransfer(t) {
    const asked = [];
    const { ValueKind: K, BrsString, Int32, BrsBoolean, BrsInvalid } = T;
    const method = (name, args, returns, impl) => new T.Callable(name, {
        signature: { args: args.map((a) => new T.StdlibArgument(a, K.Dynamic)), returns }, impl: (_, ...values) => impl(...values),
    });
    class Fake extends T.BrsComponent {
        constructor(name, methods) {
            super(name);
            this.kind = K.Object;
            this.registerMethods({ ifFake: methods });
        }
        toString() { return `<Component: ${this.getComponentName()}>`; }
        equalTo(other) { return BrsBoolean.from(this === other); }
    }
    const transfer = () => {
        let url = "", port;
        const send = () => {
            asked.push(url);
            const code = Number(/http(\d{3})/.exec(url)[1]);
            port.pushMessage(new Fake("roUrlEvent", [
                method("getResponseCode", [], K.Int32, () => new Int32(code)),
                method("getString", [], K.String, () => new BrsString("{}")),
                method("getFailureReason", [], K.String, () => new BrsString("")),
            ]));
            return BrsBoolean.True;
        };
        const ignored = (name, args) => method(name, args, K.Dynamic, () => BrsInvalid.Instance);
        return new Fake("roUrlTransfer", [
            method("setPort", ["port"], K.Dynamic, (p) => { port = p; return BrsInvalid.Instance; }),
            method("setUrl", ["url"], K.Dynamic, (u) => { url = u.toString(); return BrsInvalid.Instance; }),
            method("asyncGetToString", [], K.Boolean, send),
            method("asyncPostFromString", ["body"], K.Boolean, send),
            ignored("setCertificatesFile", ["path"]), ignored("enableEncodings", ["on"]), ignored("retainBodyOnError", ["on"]),
            ignored("addHeader", ["name", "value"]), ignored("setRequest", ["method"]),
        ]);
    };
    T.BrsObjects.set("roUrlTransfer", transfer, 0);
    t.after(() => T.BrsObjects.delete("roUrlTransfer"));
    return asked;
}

// (PLAYER-002) Only an answer that says the track can't be sent as text (400 / 415 / 501) restarts the film with the
// subtitle burned in; a sign-in, missing file, busy or server error leaves the stream alone and can be tried again.
test("subtitles: an HTTP error doesn't force a video conversion", async (t) => {
    const r = await runHarness(t, { component: "components/player/PlayerScreen.brs", names: ["onSubProbe"], stub: "subtitle-http.brs" });
    assert.equal(r.cases, 10);
    t.diagnostic(`${r.checks} checks passed`);
});

// (PLAYER-011) Each refusal of a film start has its own text, and a 403 there doesn't start a sign-in check.
test("film start: HTTP errors have their own texts, a 403 isn't a refused sign-in", async (t) => {
    const asked = answeringTransfer(t);
    const r = await runHarness(t, { component: "components/tasks/PlayTask.brs", names: ["work"], stub: "play-http.brs" });
    assert.equal(r.cases, 8);
    // (each start asks once, no automatic retry; a 401 is asked again with the old Emby headers, as before)
    const starts = asked.filter((u) => u.includes("/PlaybackInfo?")).map((u) => /http(\d{3})/.exec(u)[1]);
    assert.deepEqual(starts, ["403", "404", "429", "500", "502", "503", "401", "401"]);
    t.diagnostic(`${r.checks} checks passed`);
});
