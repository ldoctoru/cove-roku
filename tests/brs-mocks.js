// Stand-ins for the Roku components the pure namespaces use that the Node BrightScript interpreter
// (@rokucommunity/brs) doesn't have, plus one fix for a difference from the device:
// - roRegistrySection: an in-memory registry, emptied by reset() before each test file; a test makes every
//   later write fail (as a full or broken registry does on the device) by writing "1" to key "writes" of the
//   section "__mockFail" ("0" turns it off again; reset() too); "1" at key "flushes" makes every later flush fail
//   instead while writes still succeed (the written value stays readable, as on the device until it's written
//   back), turned off the same way;
//   (v1.10.3 SE-04) per operation: "ok,fail,..." at key "writePlan", "flushPlan" or "deletePlan" of "__mockFail"
//   decides the next writes / flushes / deletes in order (then the switches above apply again); every write,
//   delete and flush outside "__mockFail" is logged as "write:<key>:ok", "delete:<key>:fail", "flush:ok"...,
//   read back (space-separated) from key "log" of "__mockFail" and cleared by writing "" there;
//   (v1.10.4 SE-04) a successful flush saves the section's memory as it is then (as on the device, any key's
//   flush also saves the other keys' unflushed changes): key "saved:<section>:<key>" of "__mockFail" reads the
//   saved value ("<none>" when not saved); writing "1" at "restart" puts every section back to what was saved
//   (a restart loses the unflushed changes); writing "1" at "wipe" empties memory and saved alike;
//   (v1.10.4 round 2) "<key>:<function>" at "interleave" calls that BrightScript function (no arguments) once,
//   right after the next successful write of <key>: another thread acting between two writes of a save;
//   (v1.10.6 SE-04) a number n at "writeMax" refuses every later write of a value longer than n characters (a
//   full registry refuses what would grow it, yet takes a smaller value), "" turns it off; a plan or switch
//   that says "fail" still wins;
//   (Glass3D v2 round 2) "0" at key "isDev" makes roAppInfo.IsDev() answer false (a channel-store install),
//   "1" or "" true again (brs's own answer, a sideloaded dev channel); reset() too;
//   (v1.23.0) key "visits" reads how many times any code called a node's getChild() since it was last reset
//   (writing "" there starts again): a test counts the node visits of a walk without changing the code;
// - roEVPDigest: sha1 / sha256 / md5 through Node's crypto (setup, process, update, final);
// - roRegex.replaceAll / replace: Roku writes back-references as \1, brs's replaceAll passes them to
//   JavaScript unchanged (JavaScript expects $1), so Util.redact would print "\1\2***" instead of the key.
const crypto = require("crypto");
const T = require("@rokucommunity/brs").types;

let registry = new Map(); // section name → Map(key → value)
let failWrites = false; // (test switches, see above)
let failFlushes = false;
let plans = { write: [], flush: [], delete: [] };
let opLog = [];
let saved = new Map(); // section name → Map(key → value) as last flushed
let interleave = null; // { key, fn } (see above)
let writeMax = -1; // (see above: -1 off)
let isDev = true; // roAppInfo.IsDev() (see above)
let visits = 0; // getChild() calls (see above)
let visitsHooked = false;
const FAIL_SECTION = "__mockFail";

function reset() {
    isDev = true;
    visits = 0;
    registry = new Map();
    failWrites = false;
    failFlushes = false;
    plans = { write: [], flush: [], delete: [] };
    opLog = [];
    saved = new Map();
    interleave = null;
    writeMax = -1;
}

// (true: this operation fails) the next planned outcome for it, else the switch
function fails(op, fallback) {
    const next = plans[op].shift();
    return next === undefined ? fallback : next === "fail";
}

function sectionOf(name) {
    if (!registry.has(name)) registry.set(name, new Map());
    return registry.get(name);
}

const str = (name) => new T.StdlibArgument(name, T.ValueKind.String);
const method = (name, args, returns, impl) => new T.Callable(name, { signature: { args, returns }, impl });

class RoRegistrySection extends T.BrsComponent {
    constructor(name) {
        super("roRegistrySection");
        this.kind = T.ValueKind.Object;
        const sec = () => sectionOf(name.value);
        this.registerMethods({
            ifRegistrySection: [
                method("read", [str("key")], T.ValueKind.String, (_, k) => {
                    if (name.value === FAIL_SECTION && k.value === "log") return new T.BrsString(opLog.join(" "));
                    if (name.value === FAIL_SECTION && k.value === "visits") return new T.BrsString(String(visits));
                    if (name.value === FAIL_SECTION && k.value.startsWith("saved:")) {
                        const rest = k.value.slice(6), at = rest.indexOf(":");
                        const got = saved.get(rest.slice(0, at))?.get(rest.slice(at + 1));
                        return new T.BrsString(got ?? "<none>");
                    }
                    return new T.BrsString(sec().get(k.value) ?? "");
                }),
                method("write", [str("key"), str("value")], T.ValueKind.Boolean, (interp, k, v) => {
                    if (name.value === FAIL_SECTION) {
                        if (k.value === "writes") failWrites = v.value === "1";
                        if (k.value === "flushes") failFlushes = v.value === "1";
                        const op = { writePlan: "write", flushPlan: "flush", deletePlan: "delete" }[k.value];
                        if (op) plans[op] = v.value ? v.value.split(",") : [];
                        if (k.value === "log") opLog = [];
                        if (k.value === "visits") visits = 0;
                        if (k.value === "writeMax") writeMax = v.value === "" ? -1 : Number(v.value);
                        if (k.value === "isDev") isDev = v.value !== "0";
                        if (k.value === "interleave") {
                            const at = v.value.indexOf(":");
                            interleave = at > 0 ? { key: v.value.slice(0, at), fn: v.value.slice(at + 1) } : null;
                        }
                        if (k.value === "restart" && v.value === "1") {
                            registry = new Map([...saved].map(([n, m]) => [n, new Map(m)]));
                        }
                        if (k.value === "wipe" && v.value === "1") {
                            registry = new Map([[FAIL_SECTION, sec()]]);
                            saved = new Map();
                        }
                        return T.BrsBoolean.True;
                    }
                    const fail = fails("write", failWrites) || (writeMax >= 0 && v.value.length > writeMax);
                    opLog.push(`write:${k.value}:${fail ? "fail" : "ok"}`);
                    if (fail) return T.BrsBoolean.False;
                    sec().set(k.value, v.value);
                    if (interleave && interleave.key === k.value) {
                        const name = interleave.fn, fn = interp.getCallableFunction(name);
                        interleave = null;
                        if (!fn) throw new Error("brs-mocks interleave: no function " + name);
                        fn.call(interp);
                    }
                    return T.BrsBoolean.True;
                }),
                method("delete", [str("key")], T.ValueKind.Boolean, (_, k) => {
                    if (name.value === FAIL_SECTION) return T.BrsBoolean.from(sec().delete(k.value));
                    const fail = fails("delete", false);
                    opLog.push(`delete:${k.value}:${fail ? "fail" : "ok"}`);
                    if (fail) return T.BrsBoolean.False;
                    return T.BrsBoolean.from(sec().delete(k.value));
                }),
                method("exists", [str("key")], T.ValueKind.Boolean, (_, k) => T.BrsBoolean.from(sec().has(k.value))),
                method("flush", [], T.ValueKind.Boolean, () => {
                    const fail = name.value !== FAIL_SECTION && fails("flush", failFlushes);
                    if (name.value !== FAIL_SECTION) opLog.push(`flush:${fail ? "fail" : "ok"}`);
                    if (name.value !== FAIL_SECTION && !fail) saved.set(name.value, new Map(sec()));
                    return T.BrsBoolean.from(!fail);
                }),
                method("getKeyList", [], T.ValueKind.Object, () => new T.RoArray([...sec().keys()].map((k) => new T.BrsString(k)))),
            ],
        });
    }
    toString() {
        return "<Component: roRegistrySection>";
    }
    equalTo(other) {
        return T.BrsBoolean.from(this === other);
    }
}

// roRegistry: the whole store; GetSpaceAvailable counts keys + values against Roku's 16 KB per app
const REGISTRY_BYTES = 16 * 1024;
class RoRegistry extends T.BrsComponent {
    constructor() {
        super("roRegistry");
        this.kind = T.ValueKind.Object;
        const used = () => {
            let n = 0;
            for (const [name, sec] of registry) {
                n += name.length;
                for (const [k, v] of sec) n += k.length + v.length;
            }
            return n;
        };
        this.registerMethods({
            ifRegistry: [
                method("getSpaceAvailable", [], T.ValueKind.Int32, () => new T.Int32(Math.max(0, REGISTRY_BYTES - used()))),
                method("getSectionList", [], T.ValueKind.Object, () => new T.RoList([...registry.keys()].map((k) => new T.BrsString(k)))),
                method("delete", [str("section")], T.ValueKind.Boolean, (_, s) => T.BrsBoolean.from(registry.delete(s.value))),
                method("flush", [], T.ValueKind.Boolean, () => T.BrsBoolean.True),
            ],
        });
    }
    toString() {
        return "<Component: roRegistry>";
    }
    equalTo(other) {
        return T.BrsBoolean.from(this === other);
    }
}

class RoEVPDigest extends T.BrsComponent {
    constructor() {
        super("roEVPDigest");
        this.kind = T.ValueKind.Object;
        let hash = null, algo = "";
        const bytesOf = (ba) => Buffer.from(ba.elements ?? []);
        this.registerMethods({
            ifEVPDigest: [
                method("setup", [str("digestType")], T.ValueKind.Int32, (_, t) => {
                    algo = t.value.toLowerCase();
                    try { hash = crypto.createHash(algo); return new T.Int32(0); } catch { hash = null; return new T.Int32(1); }
                }),
                method("reinit", [], T.ValueKind.Int32, () => { hash = crypto.createHash(algo); return new T.Int32(0); }),
                method("update", [new T.StdlibArgument("bytes", T.ValueKind.Object)], T.ValueKind.Void, (_, ba) => {
                    hash.update(bytesOf(ba));
                    return T.BrsInvalid.Instance;
                }),
                method("final", [], T.ValueKind.String, () => {
                    const out = hash.digest("hex");
                    hash = crypto.createHash(algo);
                    return new T.BrsString(out);
                }),
                method("process", [new T.StdlibArgument("bytes", T.ValueKind.Object)], T.ValueKind.String, (_, ba) => {
                    hash.update(bytesOf(ba));
                    const out = hash.digest("hex");
                    hash = crypto.createHash(algo);
                    return new T.BrsString(out);
                }),
            ],
        });
    }
    toString() {
        return "<Component: roEVPDigest>";
    }
    equalTo(other) {
        return T.BrsBoolean.from(this === other);
    }
}

// roRegex with Roku-style \1 back-references in replace / replaceAll
function patchedRegex(_interpreter, expression, flags) {
    const re = new T.RoRegex(expression, flags ?? new T.BrsString(""));
    const js = (s) => s.replace(/\$/g, "$$$$").replace(/\\(\d)/g, "$$$1");
    for (const name of ["replace", "replaceall"]) {
        const orig = re.getMethod(name);
        if (!orig) continue;
        const sig = orig.signatures[0];
        const fixed = new T.Callable(name, {
            signature: sig.signature,
            impl: (interp, s, r) => sig.impl(interp, s, new T.BrsString(js(r.value))),
        });
        re.methods.set(name, fixed);
    }
    return re;
}

// brs's roAppInfo with IsDev() following the "isDev" switch (every other method is brs's own)
function switchedAppInfo() {
    const info = new T.RoAppInfo();
    info.methods.set("isdev", method("isDev", [], T.ValueKind.Boolean, () => T.BrsBoolean.from(isDev)));
    return info;
}

// Counts the interpreter's own getChild() calls (a node walk), whichever component makes them
function hookVisits() {
    if (visitsHooked) return;
    visitsHooked = true;
    const call = T.Callable.prototype.call;
    T.Callable.prototype.call = function (interpreter, ...args) {
        if (this.name === "getchild") visits++;
        return call.call(this, interpreter, ...args);
    };
}

function install() {
    hookVisits();
    // (the third value is the number of CreateObject parameters, as in brs's own table)
    T.BrsObjects.set("roAppInfo", switchedAppInfo, 0);
    T.BrsObjects.set("roRegistrySection", (_, name) => new RoRegistrySection(name), 1);
    T.BrsObjects.set("roRegistry", () => new RoRegistry(), 0);
    T.BrsObjects.set("roEVPDigest", () => new RoEVPDigest(), 0);
    T.BrsObjects.set("roRegex", patchedRegex, 2);
}

module.exports = { install, reset };
