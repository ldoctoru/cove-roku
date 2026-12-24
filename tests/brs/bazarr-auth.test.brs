' (v1.11) Bazarr sign-in (source/BazarrAuth.bs) and its setup in the registry (source/Bazarr.bs)

' The page Bazarr serves with auth type "basic" (trimmed): window.Bazarr from Jinja's tojson
function bz_page(form as string) as string
    q = chr(34)
    key = "0123456789abcdef0123456789abcdef"
    head = "<!DOCTYPE html><html><head><title>Bazarr</title><script>window.Bazarr = JSON.parse(" + chr(96)
    tail = chr(96) + ");</script></head><body><div id=" + q + "root" + q + "></div></body></html>"
    if form = "plain"
        return head + "{" + q + "apiKey" + q + ": " + q + key + q + ", " + q + "baseUrl" + q + ": " + q + "/bazarr" + q + ", " + q + "canUpdate" + q + ": false}" + tail
    else if form = "u0022"
        u = chr(92) + "u0022"
        return head + "{" + u + "apiKey" + u + ": " + u + key + u + ", " + u + "baseUrl" + u + ": " + u + u + "}" + tail
    else if form = "backslash"
        b = chr(92) + q
        return head + "{" + b + "apiKey" + b + ":" + b + key + b + "}" + tail
    end if
    return head + "{" + q + "baseUrl" + q + ": " + q + q + "}" + tail
end function

sub test_basic_header()
    t_eq(BazarrAuth_basicHeader("Aladdin", "open sesame"), "Basic QWxhZGRpbjpvcGVuIHNlc2FtZQ==", "RFC 7617 example")
    t_eq(BazarrAuth_basicHeader("user", ""), "Basic dXNlcjo=", "empty password")
    t_eq(BazarrAuth_basicHeader("a", "p:w"), "Basic YTpwOnc=", "a colon in the password is kept")
end sub

sub test_extract_api_key()
    t_eq(BazarrAuth_extractApiKey(bz_page("plain")), "0123456789abcdef0123456789abcdef", "plain JSON")
    t_eq(BazarrAuth_extractApiKey(bz_page("u0022")), "0123456789abcdef0123456789abcdef", "u0022-escaped JSON")
    t_eq(BazarrAuth_extractApiKey(bz_page("backslash")), "0123456789abcdef0123456789abcdef", "backslash-escaped JSON")
    t_eq(BazarrAuth_extractApiKey(bz_page("none")), "", "a page without apiKey")
    t_eq(BazarrAuth_extractApiKey(""), "", "an empty answer")
    t_eq(BazarrAuth_extractApiKey(invalid), "", "no answer")
    q = chr(34)
    t_eq(BazarrAuth_extractApiKey("{" + q + "apiKey" + q + ": " + q + "ab/cd" + q + "}"), "", "not a key (a path character)")
    t_eq(BazarrAuth_loginFailedText(), "Bazarr login failed", "the message for it")
end sub

sub test_normalize_url()
    n = BazarrAuth_normalizeUrl("https://bazarr.example.com/")
    t_eq(n.url, "https://bazarr.example.com", "trailing slash dropped")
    t_eq(n.error, "", "no error")
    t_eq(BazarrAuth_normalizeUrl("https://nas.example.com/bazarr//").url, "https://nas.example.com/bazarr", "path prefix kept")
    t_eq(BazarrAuth_normalizeUrl("  bazarr.example.com:6767 ").url, "https://bazarr.example.com:6767", "https:// added")
    t_eq(BazarrAuth_normalizeUrl("HTTPS://Bz.example.com").url, "HTTPS://Bz.example.com", "upper-case scheme")
    h = BazarrAuth_normalizeUrl("http://192.168.1.5:6767")
    t_eq(h.url, "", "plain http refused")
    t_ok(h.error.instr("https://") >= 0, "and said so: " + h.error)
    t_ok(BazarrAuth_normalizeUrl("ftp://x").error <> "", "another scheme")
    t_ok(BazarrAuth_normalizeUrl("").error <> "", "empty")
    t_ok(BazarrAuth_normalizeUrl("https://").error <> "", "no host")
    t_ok(BazarrAuth_normalizeUrl("https://user:pw@host").error <> "", "credentials in the address")
    t_ok(BazarrAuth_normalizeUrl("https://host/a b").error <> "", "a space")
end sub

sub test_api_headers_and_logs()
    h = BazarrAuth_apiHeaders("liviu", "s3cret!", "0123456789abcdef0123456789abcdef")
    t_eq(h["X-API-KEY"], "0123456789abcdef0123456789abcdef", "X-API-KEY on /api")
    t_eq(h["Authorization"], BazarrAuth_basicHeader("liviu", "s3cret!"), "Basic too")
    t_eq(BazarrAuth_pageHeaders("liviu", "s3cret!")["Authorization"], BazarrAuth_basicHeader("liviu", "s3cret!"), "the page gets Basic")
    t_ok(BazarrAuth_pageHeaders("liviu", "s3cret!")["X-API-KEY"] = invalid, "and no key")
    shown = BazarrAuth_logHeaders(h)
    t_eq(shown, "Accept: application/json, Authorization: ***, X-API-KEY: ***", "the headers as logged")
    t_ok(shown.instr("0123456789abcdef") < 0, "no key in the log")
    t_ok(shown.instr(BazarrAuth_basicHeader("liviu", "s3cret!").mid(6)) < 0, "no Basic value in the log")
    line = BazarrAuth_masked("failed: s3cret! key 0123456789abcdef0123456789abcdef", ["s3cret!", "0123456789abcdef0123456789abcdef"])
    t_eq(line, "failed: *** key ***", "secrets masked in a line")
    t_eq(BazarrAuth_masked("x", ["", "ab"]), "x", "short or empty secrets ignored")
    t_eq(BazarrAuth_ownerOf({ url: "https://b", user: "u" }), "https://b|u", "the key's owner")
end sub

sub test_config_saved_whole()
    t_ok(not Bazarr_isConfigured(), "nothing set up")
    t_ok(Bazarr_saveField("url", "https://bz.example.com"), "address saved")
    t_ok(not Bazarr_isConfigured(), "an address alone isn't enough")
    t_ok(Bazarr_saveField("user", "liviu"), "user saved")
    t_ok(Bazarr_saveField("pass", "pw"), "password saved")
    cfg = Bazarr_config()
    t_eq(cfg, { pass: "pw", url: "https://bz.example.com", user: "liviu" }, "read back")
    t_ok(Bazarr_isConfigured(), "set up")
    sec = CreateObject("roRegistrySection", "__mockFail")
    t_eq(sec.read("saved:Cove:bazarr"), Util_readText("bazarr"), "flushed (committed)")
    t_eq(Bazarr_maskedPass("pw"), "••••••••", "the password row is masked")
    t_eq(Bazarr_maskedPass(""), "Not set", "no password")
end sub

' (v1.10.4 / v1.10.6 SE-04) a save the registry refuses keeps the last saved setup and says false
sub test_config_refused_save()
    Bazarr_saveConfig({ url: "https://bz.example.com", user: "liviu", pass: "pw" })
    Bazarr_holdKey(Bazarr_config(), "0123456789abcdef0123456789abcdef")
    sec = CreateObject("roRegistrySection", "__mockFail")
    sec.write("flushes", "1")
    t_ok(not Bazarr_saveField("user", "other"), "refused flush: false")
    sec.write("flushes", "0")
    t_eq(Bazarr_config().user, "liviu", "the saved user stays")
    t_eq(Bazarr_heldKey(Bazarr_config()), "0123456789abcdef0123456789abcdef", "and its key")
    sec.write("writes", "1")
    t_ok(not Bazarr_saveField("url", "https://new.example.com"), "refused write: false")
    sec.write("writes", "0")
    t_eq(Bazarr_config().url, "https://bz.example.com", "the saved address stays")
    t_ok(Bazarr_saveField("user", "other"), "a later save works")
    t_eq(Bazarr_heldKey(Bazarr_config()), "", "a new user forgets the key")
    t_ok(Bazarr_saveConfig({ url: "", user: "", pass: "" }), "removed")
    t_ok(not Bazarr_isConfigured(), "gone")
end sub

' the key is never written to the registry, and Reset All clears the setup and the key held in memory (v1.22.0 B4)
sub test_key_memory_only_and_reset()
    Bazarr_saveConfig({ url: "https://bz.example.com", user: "liviu", pass: "pw" })
    Bazarr_holdKey(Bazarr_config(), "0123456789abcdef0123456789abcdef")
    sec = CreateObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        t_ok(sec.read(k).instr("0123456789abcdef") < 0, "no key in " + k)
    end for
    t_eq(Bazarr_heldKey({ url: "https://other", user: "liviu" }), "", "another setup gets no key")
    t_ok(not PrefScope_isPersonal("bazarr"), "one setup for every profile")
    Prefs_resetAll()
    t_eq(Bazarr_config().user, "", "Reset All clears the user")
    t_eq(Bazarr_config().pass, "", "and the password")
    t_eq(Bazarr_config().url, "", "and the address")
    t_ok(not Bazarr_isConfigured(), "Bazarr is not set up any more")
    t_eq(Bazarr_heldKey({ url: "https://bz.example.com", user: "liviu" }), "", "and the key held in memory is gone")
end sub

sub test_failure_texts()
    t_eq(Bazarr_failureText({ code: 401 }), "Bazarr login failed: check the user name and password.", "401")
    t_eq(Bazarr_failureText({ code: 403 }), "Bazarr login failed: check the user name and password.", "403")
    t_eq(Bazarr_failureText({ code: 200, loginFailed: true }), "Bazarr login failed: check the user name and password.", "no key in the page")
    t_eq(Bazarr_failureText({ code: -1, timedOut: true }), "Bazarr didn't answer in time.", "timeout")
    t_eq(Bazarr_failureText({ code: -1 }), "Can't reach Bazarr. Check the address and the network.", "no network")
    t_eq(Bazarr_failureText({ code: 404 }), "Bazarr answered with an error (404).", "another code")
end sub
