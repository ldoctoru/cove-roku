// The interpreter has no roUrlTransfer: a stand-in whose answers a test scripts, so the deployed Api.execute runs
// offline. answer(url, n) → { code, body, reason } for the n-th request (from 0), or null for a server that never
// answers. Returns the requests made ({ method, url }). Removed after the test.
const T = require("@rokucommunity/brs").types;

function scriptedTransfer(t, answer) {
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
        let url = "", verb = "GET", port;
        const send = () => {
            const got = answer(url, asked.length);
            asked.push({ method: verb, url });
            if (got) {
                port.pushMessage(new Fake("roUrlEvent", [
                    method("getResponseCode", [], K.Int32, () => new Int32(got.code)),
                    method("getString", [], K.String, () => new BrsString(got.body ?? "")),
                    method("getFailureReason", [], K.String, () => new BrsString(got.reason ?? "")),
                ]));
            }
            return BrsBoolean.True;
        };
        const nothing = (name, args, impl) => method(name, args, K.Dynamic, (...v) => { impl?.(...v); return BrsInvalid.Instance; });
        return new Fake("roUrlTransfer", [
            nothing("setPort", ["port"], (p) => { port = p; }),
            nothing("setUrl", ["url"], (u) => { url = u.toString(); }),
            nothing("setRequest", ["method"], (v) => { verb = v.toString(); }),
            method("asyncGetToString", [], K.Boolean, send),
            method("asyncPostFromString", ["body"], K.Boolean, send),
            nothing("asyncCancel", []), nothing("setCertificatesFile", ["path"]), nothing("enableEncodings", ["on"]),
            nothing("retainBodyOnError", ["on"]), nothing("addHeader", ["name", "value"]),
        ]);
    };
    T.BrsObjects.set("roUrlTransfer", transfer, 0);
    t.after(() => T.BrsObjects.delete("roUrlTransfer"));
    return asked;
}

module.exports = { scriptedTransfer };
