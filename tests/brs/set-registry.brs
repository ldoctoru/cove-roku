' (review19 PR9) Settings' registry and labels, before and after the restyle: tests/scripts/settings-look.test.js runs
' the deployed SettingsPages rows and SettingsScreen applyValue on the SetRegistry page (tests/brs/set-registry-page.brs)
' for every tab and sub-list, prints each as a "SNAP" line and compares them with the snapshot taken at df85a52
' (tests/scripts/settings-registry.json): the tabs, every row's kind, id, label, value, default, choices and switch
' state, and what applying each choice value and switch state writes to the registry.
sub Main()
    t_begin("set-registry")
    t_case("fixture_tabs_pages_and_applied_values")
    p = createObject("roSGNode", "SetRegistry")
    r = p.callFunc("prime", {})
    t_eq(r.userId, "u1", "the first profile is on Home")
    t_ok(r.keys > 0, "the fixture is saved")
    print "SNAP " + FormatJson({ what: "tabs", lines: p.callFunc("tabs", {}) })
    pages = [["general", false], ["navPlace:top", false], ["navPlace:top", true], ["home", false], ["homeLibRows", false], ["homeMyMedia", false], ["homeOrder", false],
        ["libraries", false], ["libOrder", false], ["subtitles", false], ["playback", false], ["connect", false], ["bazarr", false], ["srv:s2", false], ["srv:s1", false],
        ["profiles", false], ["prof:u2", false], ["prof:u1", false], ["remote", false], ["about", false]]
    for each pg in pages
        got = p.callFunc("page", { pid: pg[0], order: pg[1] })
        t_ok(got.rows.count() > 0, pg[0] + ": rows")
        key = pg[0]
        if pg[1] then key = key + "+order"
        print "SNAP " + FormatJson({ what: "page:" + key, title: got.title, lines: got.rows })
        if not pg[1]
            print "SNAP " + FormatJson({ what: "apply:" + key, lines: p.callFunc("sweep", { pid: pg[0], order: false }) })
        end if
    end for
    t_end()
end sub
