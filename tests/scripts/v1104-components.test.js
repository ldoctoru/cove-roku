const assert = require("node:assert/strict");
const test = require("node:test");
const { runHarness } = require("./component-harness");

// (v1.10.4 AP-3 / UX-9) Now Playing: each poll carries a generation; an answer older than the list on screen (a
// newer poll's answer or a live push) is dropped; a released page stops its poll.
test("now playing: a slow poll answer can't overwrite a newer list or a live push", async (t) => {
    const r = await runHarness(t, {
        component: "components/nowplaying/NowPlayingScreen.brs",
        // (review19 PR8) + the polls no newer than the list shown let go (dropOldPolls)
        names: ["refresh", "onSessions", "onLiveSessions", "onReleased", "dropOldPolls"],
        stub: "nowplaying-poll.brs",
    });
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 24, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.10.4 AP-5) Live Home updates: rows carry their row id from the build (HomeTask.buildRows / tagRowId) and a
// refreshed row replaces, removes or is placed by that id (HomeScreen.onLiveRows), not by its title.
test("home: a live row update changes only the row with its id when two rows share a title", async (t) => {
    const r = await runHarness(t, {
        parts: [
            { component: "components/home/HomeScreen.brs", names: ["onLiveRows", "rowIndexById", "rowIdsOf"] },
            { component: "components/tasks/HomeTask.brs", names: ["buildRows", "tagRowId"] },
        ],
        stub: "home-live-rows.brs",
    });
    assert.equal(r.cases, 5);
    assert.ok(r.checks >= 11, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.10.4 AP-6) Library paging: a page whose titles are all hidden by the rating limit asks for the next one
// (up to LibGrid.autoPageMax in a row, then a Keep Looking panel) until a title shows or the server total is reached.
test("library: a fully hidden first page keeps paging, bounded", async (t) => {
    const r = await runHarness(t, {
        // (review19 PR5 round 3) + the Loading... line drawn from the view (paintStatus), taken when deployed
        parts: [{ component: "components/library/LibraryScreen.brs", names: ["onPage", "realCount", "pageMore", "onErrorChosen"], optional: ["paintStatus"] }],
        stub: "library-paging.brs",
    });
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 25, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.10.4 AP-7) Shuffle: a failed search (no answer, an HTTP error, a wrong shape) is an error with a retry
// notice, not an empty pool; the whole pool is tried only after the unwatched search answered with nothing.
test("shuffle: a failed search is an error, an empty answer is an empty pool", async (t) => {
    const r = await runHarness(t, {
        parts: [
            { component: "components/tasks/ShuffleTask.brs", names: ["work", "pick", "filterPart", "fetchItems", "seriesFailure", "mix"] },
            { component: "components/library/LibraryScreen.brs", names: ["ownsShuffle", "onShuffle", "onShuffleError"] },
        ],
        stub: "shuffle-failure.brs",
    });
    assert.equal(r.cases, 17);
    assert.ok(r.checks >= 69, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.10.4 AP-8) Notices: a check reads pages of 40 back to the mark (at most 5), a failed page saves nothing, and
// titles at the mark's second (also across a page boundary) are announced once.
test("notices: a burst over 40 is read back to the mark, ties announced once", async (t) => {
    const r = await runHarness(t, {
        component: "components/tasks/NoticesTask.brs",
        names: ["checkNew", "noticeItems", "storeKey", "readStore", "writeEntry", "noticePageSize", "ratedFresh"],
        stub: "notices-paging.brs",
    });
    // (v1.10.5 AP-8: + the fixed-feed tie at the page limit, in the same and in another order; + the known limit
    // of more than 40 titles of one second at the page limit: the wildcard, logged, the rest not announced)
    // (v1.10.6 AP-8: more than 40 there are kept by their tails and the rest announced; the known limit moves to
    // more than 120: the wildcard, logged, the rest not announced)
    assert.equal(r.cases, 11);
    assert.ok(r.checks >= 45, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.10.4 AP-8, round 3) A failed series-rating or My Shows lookup fails the check (nothing saved or announced); the
// next healthy check announces the titles; an empty but good answer is not a failure.
test("notices: a failed series lookup fails the check, a healthy retry announces", async (t) => {
    const r = await runHarness(t, {
        component: "components/tasks/NoticesTask.brs",
        names: ["checkNew", "noticeItems", "storeKey", "readStore", "writeEntry", "noticePageSize", "ratedFresh", "followedSeries", "recordCount",
            "noticeSeriesRounds"],
        stub: "notices-lookups.brs",
    });
    // (v1.10.6 AP-8: + more than 60 unrated series, all looked up)
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 70, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.10.4 UX-1) Library refresh (back after playback / a change): the usual page sizes up to the focused card (the
// first at most restoreCap, then 96, at most refreshCap in all), collected off screen and shown together.
test("library: a refresh reloads in normal pages up to the focused card", async (t) => {
    const r = await runHarness(t, {
        // (review19 PR5 round 3) + paintStatus, taken when deployed
        parts: [{ component: "components/library/LibraryScreen.brs", names: ["onRefresh", "refreshPage", "onPage", "onError", "realCount", "pageMore"], optional: ["paintStatus"] }],
        stub: "library-refresh.brs",
    });
    assert.equal(r.cases, 5);
    assert.ok(r.checks >= 40, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.10.4 UX-2) See All back after playback / a change: the pages up to the focused card (as the library's refresh),
// held off screen and shown on that card, not the first 36 with the focus on the last of them.
test("see all: back after a change lands on the same card past the first page", async (t) => {
    const r = await runHarness(t, {
        component: "components/seeall/SeeAllScreen.brs",
        names: ["onFocusChanged", "reload", "refreshPage", "detachPage", "onPage", "onErrorChosen", "keptCard", "onError", "pageMore", "focusedId"],
        stub: "seeall-refresh.brs", noHostObserve: true,
    });
    assert.equal(r.cases, 17);
    assert.ok(r.checks >= 70, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.10.4 UX-3) Home hero: Play on a series plays it as the Play key does (QuickPlay.cardAction: next up / first
// unwatched), not its page; films unchanged; the Audio Guide says what the button does.
test("home: the hero's Play on a series plays it", async (t) => {
    const r = await runHarness(t, {
        component: "components/home/HomeScreen.brs",
        names: ["useButton", "speakHero"],
        stub: "home-hero.brs",
    });
    assert.equal(r.cases, 7);
    assert.ok(r.checks >= 14, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (v1.10.4 UX-4) Search: the last term comes back on a new Search page for the session (m.global.searchMemo, per server
// and profile), never written to the registry.
test("search: the last term is kept for the session", async (t) => {
    const r = await runHarness(t, {
        component: "components/search/SearchScreen.brs",
        names: ["onServer", "keepTerm"],
        stub: "search-term.brs",
    });
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 9, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("Find library queries, saved filters, reset and replacement at index zero", async (t) => {
    const r = await runHarness(t, {
        component: "components/library/LibraryScreen.brs",
        names: ["filterQuery", "feed", "tagQuery", "sortQuery", "sortDescending", "saveFilters", "resetFilters", "activeFilters", "groupApplies", "groupingOn", "findPosition", "rememberPosition", "positionKeyNow", "realCount", "isPlaceholder"],
        stub: "find-library.brs",
    });
    assert.equal(r.cases, 3);
    t.diagnostic(`${r.checks} checks passed`);
});

test("Find list transport preserves scope and fails closed", async (t) => {
    const r = await runHarness(t, {
        component: "components/tasks/ItemsTask.brs",
        names: ["work"],
        stub: "find-boundaries.brs",
    });
    assert.equal(r.cases, 4);
    t.diagnostic(`${r.checks} checks passed`);
});
