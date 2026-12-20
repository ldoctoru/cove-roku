const test = require("node:test");
const assert = require("node:assert/strict");
const read = file => require("node:fs").readFileSync("src/components/" + file, "utf8");

test("Settings overview derives categories from the registry", () => {
    assert.match(read("settings/SettingsScreen.bs"), /sub drawOverview\(\)[\s\S]*m.tabList.count\(\)/);
});
