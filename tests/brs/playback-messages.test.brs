' Why playback ended, in plain words, and the "Connection" row of Playback Info
sub test_stall_of_a_conversion()
    for each method in ["Transcode", "DirectStream"]
        text = Playback_stopText("stall", method)
        t_ok(text.startsWith("The server couldn't convert the video fast enough, or the connection was too slow. "), method + ": " + text)
        for each tip in ["Quality menu", "Wi-Fi", "cable", "server's load"]
            t_ok(text.instr(tip) >= 0, method + " says: " + tip)
        end for
    end for
end sub

sub test_stall_of_direct_play()
    for each method in ["DirectPlay", ""]
        t_eq(Playback_stopText("stall", method), "The video stopped loading.", "no conversion blamed: " + method)
    end for
end sub

sub test_other_ends_after_a_conversion()
    leads = { "video error": "This video can't be played on this Roku.", "early end": "The video stopped before its end.", "no start": "The server didn't start the video." }
    for each why in leads
        t_eq(Playback_stopText(why, "DirectPlay"), leads[why], why + ": direct play as before")
        for each method in ["Transcode", "DirectStream"]
            text = Playback_stopText(why, method)
            t_ok(text.startsWith(leads[why] + " The server may be converting too slowly, or the connection may be too slow. "), why + " " + method + ": " + text)
            t_ok(text.instr("Quality menu") > 0 and text.instr("Wi-Fi") > 0 and text.instr("server's load") > 0, why + " " + method + ": what to try")
        end for
    end for
end sub

' (ErrorPanel: the first sentence is the title, the rest at most three lines of 80; with the longest retry time)
sub test_the_texts_fit_the_error_panel()
    for each why in ["stall", "video error", "early end", "no start"]
        text = Playback_stopText(why, "Transcode") + " Retry from 12:34:56."
        at = text.instr(". ")
        t_ok(Util_wrapLines(text.left(at + 1), 64, 9).count() <= 3, why + ": title")
        t_ok(Util_wrapLines(text.mid(at + 2), 80, 9).count() <= 3, why + ": text")
    end for
end sub

sub test_connectionText()
    near = "Local network (by address)"
    far = "Remote (by address)"
    table = [
        ["http://10.0.0.2:8096", near], ["http://172.16.0.1", near], ["http://172.31.255.255:8096", near], ["https://192.168.1.20:8920/emby", near],
        ["http://169.254.3.4:8096", near], ["http://127.0.0.1:8096", near], ["http://localhost:8096", near], ["http://nas:8096", near],
        ["http://NAS.local:8096", near], ["https://media.lan", near], ["http://emby.home/", near], ["http://nas.local.:8096", near],
        ["192.168.1.20:8096", near], ["http://user:pw@192.168.1.20:8096", near],
        ["http://[::1]:8096", near], ["http://[fe80::1]:8096", near], ["http://[fe80::1%25eth0]:8096", near], ["https://[fd00::1]", near], ["http://[::ffff:192.168.1.5]:8096", near],
        ["http://172.15.0.1", far], ["http://172.32.0.1", far], ["http://192.169.1.1", far], ["http://8.8.8.8:8096", far], ["http://11.0.0.1", far],
        ["https://emby.example.com", far], ["https://emby.example.com:8920/emby", far], ["https://10.example.com", far], ["https://nas.lan.example.com", far],
        ["http://192.168.1.20.example.com", far], ["https://[2001:db8::1]:8920", far], ["http://[::ffff:8.8.8.8]", far],
        ["http://100.64.0.1:8096", far], ["http://nas.tail1234.ts.net:8096", far],
        ["", "Unknown"], ["http://", "Unknown"], ["http://:8096", "Unknown"], ["not an address", "Unknown"], ["http://999.1.1.1", "Unknown"], ["http://192.168.01.5", "Unknown"],
        ["http://1.2.3", "Unknown"], ["http://134744072", "Unknown"], ["http://0x7f000001", "Unknown"], ["http://0.0.0.0:8096", "Unknown"], ["http://[::]:8096", "Unknown"],
        ["http://fd00::1", "Unknown"], ["http://[fd00::1", "Unknown"], ["http://[zz::1]", "Unknown"], ["http://nas:port", "Unknown"], ["http://a..b", "Unknown"]
    ]
    for each row in table
        t_eq(MediaInfo_connectionText(row[0]), row[1], "'" + row[0] + "'")
    end for
end sub
