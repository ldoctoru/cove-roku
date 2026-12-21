' (v1.10.4 UX-4) Search keeps its last term for the session, run by tests/scripts/v1104-components.test.js:
' onServer and keepTerm from build/staging/components/search/SearchScreen.brs; the page around them is stubbed
' here (m.global is a node, as on the device; nothing goes to the registry).
sub Main()
    t_begin("search-term")
    t_case("term_comes_back_on_a_new_search_page")
    t_st_back()
    t_case("first_visit_empty")
    t_st_first()
    t_case("other_profile_starts_empty")
    t_st_profile()
    t_case("server_set_again_does_not_retype")
    t_st_once()
    t_case("emptied_box_remembered_empty")
    t_st_emptied()
    t_case("nothing_in_the_registry")
    t_st_registry()
    t_st_purge()
    t_end()
end sub

' A new Search page (MainScene pushes a fresh one each time): its keyboard and the server, as MainScene sets it
sub t_st_page(uid as string)
    editBox = createObject("roSGNode", "ContentNode")
    editBox.addFields({ cursorPosition: 0 })
    m.keyboard = { text: "", textEditBox: editBox }
    m.recalled = false
    m.top = { server: { url: "http://nas:8096", userId: uid } }
    onServer()
end sub

sub t_st_back()
    m.global = createObject("roSGNode", "Node")
    t_st_page("u1")
    m.keyboard.text = "dune"
    keepTerm("dune")
    t_st_page("u1")
    t_eq(m.keyboard.text, "dune", "the last term typed again (was empty)")
    t_eq(m.keyboard.textEditBox.cursorPosition, 4, "the cursor after it")
end sub

sub t_st_first()
    m.global = createObject("roSGNode", "Node")
    t_st_page("u1")
    t_eq(m.keyboard.text, "", "empty")
    t_eq(m.global.hasField("searchMemo"), false, "nothing kept before a search")
end sub

sub t_st_profile()
    m.global = createObject("roSGNode", "Node")
    t_st_page("u1")
    keepTerm("alien")
    t_st_page("kid")
    t_eq(m.keyboard.text, "", "another profile's term not shown")
    keepTerm("bluey")
    t_st_page("kid")
    t_eq(m.keyboard.text, "bluey", "its own")
    t_st_page("u1")
    t_eq(m.keyboard.text, "alien", "the other profile retained its own recall")
end sub

sub t_st_once()
    m.global = createObject("roSGNode", "Node")
    t_st_page("u1")
    keepTerm("dune")
    t_st_page("u1")
    m.keyboard.text = "du"
    onServer()
    t_eq(m.keyboard.text, "du", "what is being typed stays")
end sub

sub t_st_emptied()
    m.global = createObject("roSGNode", "Node")
    t_st_page("u1")
    keepTerm("dune")
    keepTerm("")
    t_st_page("u1")
    t_eq(m.keyboard.text, "", "cleared on purpose: empty next time")
end sub

sub t_st_registry()
    m.global = createObject("roSGNode", "Node")
    t_st_page("u1")
    keepTerm("dune")
    reg = createObject("roRegistry")
    found = false
    for each sec in reg.GetSectionList()
        s = createObject("roRegistrySection", sec)
        for each k in s.GetKeyList()
            if Instr(1, LCase(Util_toText(s.Read(k))), "dune") > 0 then found = true
        end for
    end for
    t_ok(not found, "the term is not saved to the registry")
end sub

sub t_st_purge()
    m.global = createObject("roSGNode", "Node")
    t_st_page("u1")
    key = Items_searchKey(m.top.server)
    keepTerm("alpha", true)
    t_eq(Items_recentTerms(m.global.searchMemo, key).count(), 1, "selection retained")
    m.recalled = false
    m.top.server.maxRating = "PG"
    m.keyboard.text = ""
    onServer()
    t_eq(m.keyboard.text, "", "limited profile has no recall")
    t_eq(Items_recentTerms(m.global.searchMemo, key).count(), 0, "policy purged history")
    t_st_page("u1")
    keepTerm("beta", true)
    Servers_clearFindSession()
    t_eq(Items_recallTerm(m.global.searchMemo, key), "", "session purge forgets the term")
    t_eq(Items_recentTerms(m.global.searchMemo, key).count(), 0, "session purge forgets history")
    keepTerm("gamma", true)
    m.global = createObject("roSGNode", "Node")
    t_st_page("u1")
    t_eq(m.keyboard.text, "", "restart has no recall")
end sub
