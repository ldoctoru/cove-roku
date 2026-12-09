' (v1.11) Bazarr's failures as short messages (source/Bazarr.bs failureText / errorDetail): no network, a wrong
' login, a timeout (each op its own), nothing found, Bazarr busy or failing

sub test_login_and_network()
    login = "Bazarr login failed: check the user name and password."
    t_eq(Bazarr_failureText({ code: 401 }, "search"), login, "401")
    t_eq(Bazarr_failureText({ code: 403 }, "test"), login, "403")
    t_eq(Bazarr_failureText({ code: 200, loginFailed: true }, "match"), login, "a page without a key")
    net = "Can't reach Bazarr. Check the address and the network."
    t_eq(Bazarr_failureText({ code: -1 }, "search"), net, "no network")
    t_eq(Bazarr_failureText({ code: -6 }, "test"), net, "a host that doesn't resolve")
    t_eq(Bazarr_failureText(invalid), net, "no answer at all")
    t_eq(Bazarr_failureText({ code: invalid }), net, "no code")
end sub

sub test_timeouts()
    t_eq(Bazarr_failureText({ code: -1, timedOut: true }, "test"), "Bazarr didn't answer in time.", "20 s calls")
    t_eq(Bazarr_failureText({ code: -1, timedOut: true }, "search"), "Bazarr's subtitle providers didn't answer within a minute. Try again later.", "a search")
    t_eq(Bazarr_failureText({ code: -1, timedOut: true }, "download"), "Bazarr's subtitle providers didn't answer within a minute. Try again later.", "a download")
    t_ok(Bazarr_failureText({ code: -1, timedOut: true }, "translate").startsWith("Bazarr didn't finish the translation in 5 minutes."), "a translation")
    t_eq(Bazarr_timeoutOf("match"), 20000, "match 20 s")
    t_eq(Bazarr_timeoutOf("signIn"), 20000, "sign-in 20 s")
    t_eq(Bazarr_timeoutOf("translate"), 300000, "translate 5 min")
end sub

sub test_busy_and_server_errors()
    t_eq(Bazarr_failureText({ code: 503 }, "search"), "Bazarr is busy or not reachable right now (503). Try again in a moment.", "503")
    t_eq(Bazarr_failureText({ code: 502 }, "match"), "Bazarr is busy or not reachable right now (502). Try again in a moment.", "502 from a proxy")
    t_eq(Bazarr_failureText({ code: 504 }, "download"), "Bazarr is busy or not reachable right now (504). Try again in a moment.", "504")
    t_eq(Bazarr_failureText({ code: 429 }, "search"), "Bazarr is busy or not reachable right now (429). Try again in a moment.", "429")
    q = chr(34)
    t_eq(Bazarr_failureText({ code: 500, text: q + "Movie file not found. Path mapping issue?" + q }, "download"), "Bazarr had an error (500): Movie file not found. Path mapping issue?", "Bazarr's own message")
    t_eq(Bazarr_failureText({ code: 500, text: "<html>Internal Server Error</html>" }, "search"), "Bazarr had an error (500). Its log says why.", "an HTML page isn't shown")
    t_eq(Bazarr_failureText({ code: 404 }, "search"), "Bazarr can't find this title's file (404). Refresh the title in Bazarr and try again.", "404 on a search")
    t_eq(Bazarr_failureText({ code: 404 }, "test"), "Bazarr answered with an error (404).", "404 elsewhere")
    t_eq(Bazarr_failureText({ code: 418 }, "langs"), "Bazarr answered with an error (418).", "another code")
end sub

sub test_translate_errors()
    t_eq(Bazarr_failureText({ code: 502 }, "translate"), "Bazarr couldn't translate it (502). Check the translator in Bazarr's settings.", "translation failed")
    t_eq(Bazarr_failureText({ code: 415 }, "translate"), "That subtitle can't be translated (415).", "415")
    t_eq(Bazarr_failureText({ code: 409 }, "translate"), "Bazarr couldn't write the translated file (409). Its log says why.", "409")
    ' (v1.11.1) 404: the subtitle not indexed (Bazarr's message or none) or the title not found, each actionable
    qq = chr(34)
    t_eq(Bazarr_failureText({ code: 404, text: qq + "Subtitles file is not indexed by Bazarr" + qq }, "translate"), "Bazarr hasn't indexed this subtitle (404): Refresh the title in Bazarr, then try again.", "404 not indexed")
    t_eq(Bazarr_failureText({ code: 404, text: "" }, "translate"), "Bazarr hasn't indexed this subtitle (404): Refresh the title in Bazarr, then try again.", "404 without a message")
    t_eq(Bazarr_failureText({ code: 404, text: qq + "Episode not found" + qq }, "translate"), "Bazarr can't find this title (404). Refresh the title in Bazarr and try again.", "404 episode not found")
    t_eq(Bazarr_failureText({ code: 404 }, "search"), "Bazarr can't find this title's file (404). Refresh the title in Bazarr and try again.", "a search's 404 unchanged")
    q = chr(34)
    t_eq(Bazarr_failureText({ code: 500, text: q + "Subtitles file not found. Path mapping issue?" + q }, "translate"), "Bazarr had an error (500): Subtitles file not found. Path mapping issue?", "500 with the message")
end sub

sub test_error_detail()
    q = chr(34)
    t_eq(Bazarr_errorDetail(q + "Unknown action" + q), "Unknown action", "a JSON string")
    t_eq(Bazarr_errorDetail("Provider throttled"), "Provider throttled", "plain text")
    t_eq(Bazarr_errorDetail("{" + q + "message" + q + ": 1}"), "", "an object")
    t_eq(Bazarr_errorDetail("<!DOCTYPE html>"), "", "a page")
    t_eq(Bazarr_errorDetail(invalid), "", "nothing")
    t_eq(Bazarr_errorDetail(String(120, "x")).len(), 90, "cut to 90")
    t_eq(Bazarr_errorDetail("a" + chr(10) + "b"), "a b", "one line")
end sub
