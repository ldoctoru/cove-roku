// (review19 PR9) Runs tests/brs/set-registry.brs on the deployed Settings model (build/staging) and returns its
// SNAP lines as { what -> { title, lines } }: the tabs, every page's rows and what each choice / switch writes.
// settings-look.test.js compares them with tests/scripts/settings-registry.json, the same run at df85a52.
const fs = require("node:fs");
const path = require("node:path");
const { runSceneHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const SNAPSHOT = path.join(__dirname, "settings-registry.json");

// Every sub / function of the deployed SettingsPages (each tab's rows)
function pageNames() {
    const code = fs.readFileSync(path.join(root, "build/staging/components/settings/SettingsPages.brs"), "utf8");
    return [...code.matchAll(/^(?:sub|function) (\w+)\(/gm)].map((m) => m[1]);
}

// The SettingsScreen handlers a change runs through (draw, the PIN steps and dialogs are the stub's)
const screenNames = ["applyValue", "labelOf", "capital", "serverKey", "libTitle", "homeLibs", "navLibs", "isRestricted", "restrictedNote",
    "libGuarded", "profileSub", "currentServer", "guarded", "runAct", "onOff", "newEntry", "setRating"];

async function settingsSnapshot(t) {
    const fn = (n) => `<function name="${n}" />`;
    const r = await runSceneHarness(t, {
        main: "set-registry.brs",
        components: [{
            name: "SetRegistry", stub: "set-registry-page.brs",
            iface: '<field id="server" type="assocarray" /><field id="themeChanged" type="boolean" alwaysNotify="true" /><field id="action" type="assocarray" alwaysNotify="true" />'
                + ["prime", "page", "sweep", "tabs"].map(fn).join(""),
            parts: [
                { component: "components/settings/SettingsPages.brs", names: pageNames() },
                { component: "components/settings/SettingsScreen.brs", names: screenNames },
            ],
        }],
    });
    const out = {};
    for (const line of r.stdout.split("\n")) {
        if (!line.startsWith("SNAP ")) continue;
        let v;
        try {
            v = JSON.parse(line.slice(5));
        } catch (e) {
            throw new Error(`${e.message}: ${line.slice(0, 300)}`);
        }
        out[v.what] = { title: v.title === undefined ? null : v.title, lines: v.lines };
    }
    return { snap: out, checks: r.checks, cases: r.cases };
}

module.exports = { settingsSnapshot, SNAPSHOT };
