' Subs.parseSrt / srtTime (source/Subs.bs)
function t_srt(lines as object) as string
    return lines.join(chr(10))
end function

sub test_parseSrt_basic()
    cues = Subs_parseSrt(t_srt(["1", "00:00:01,000 --> 00:00:02,500", "Hello", "", "2", "00:01:02,250 --> 00:01:04,000", "Line one", "Line two", ""]))
    t_eq(cues.count(), 2, "two cues")
    t_eq(cues[0].s, 1, "start 1")
    t_eq(cues[0].e, 2.5, "end 1")
    t_eq(cues[0].t, "Hello", "text 1")
    t_eq(cues[1].s, 62.25, "start 2")
    t_eq(cues[1].t, "Line one" + chr(10) + "Line two", "two lines")
end sub

sub test_parseSrt_tagsAndCrLf()
    text = "1" + chr(13) + chr(10) + "00:00:05,000 --> 00:00:06,000 X1:10 X2:20" + chr(13) + chr(10) + "{\an8}<i>Up</i> <font color=" + chr(34) + "red" + chr(34) + ">here</font>" + chr(13) + chr(10)
    cues = Subs_parseSrt(text)
    t_eq(cues.count(), 1, "one cue")
    t_eq(cues[0].t, "Up here", "tags dropped")
    t_eq(cues[0].e, 6, "position hints after the time ignored")
end sub

sub test_parseSrt_noBlankLine()
    ' (a malformed file: the next number and timing line follow without a blank line)
    cues = Subs_parseSrt(t_srt(["1", "00:00:01,000 --> 00:00:02,000", "One", "2", "00:00:03,000 --> 00:00:04,000", "Two"]))
    t_eq(cues.count(), 2, "two cues")
    t_eq(cues[0].t, "One", "the number is not text")
    t_eq(cues[1].t, "Two", "second")
end sub

sub test_parseSrt_sortedAndFiltered()
    cues = Subs_parseSrt(t_srt(["2", "00:00:09,000 --> 00:00:10,000", "Later", "", "1", "00:00:01,000 --> 00:00:02,000", "Sooner", "", "3", "00:00:05,000 --> 00:00:04,000", "Backwards", "", "4", "00:00:06,000 --> 00:00:07,000", "<i></i>", ""]))
    t_eq(cues.count(), 2, "backwards and empty cues dropped")
    t_eq(cues[0].t, "Sooner", "sorted by start")
end sub

sub test_parseSrt_empty()
    t_eq(Subs_parseSrt(invalid), [], "invalid")
    t_eq(Subs_parseSrt(""), [], "empty")
    t_eq(Subs_parseSrt("no cues here"), [], "no timing lines")
end sub

sub test_srtTime()
    t_eq(Subs_srtTime("01:02:03,500"), 3723.5, "h:m:s,ms")
    t_eq(Subs_srtTime(" 00:00:07.25 "), 7.25, "dot and spaces")
    t_eq(Subs_srtTime("02:03"), 123, "m:s")
end sub

' One cue holding the given line; its text, or "(dropped)" when no cue came out
function t_cueText(line as string) as string
    cues = Subs_parseSrt(t_srt(["1", "00:00:01,000 --> 00:00:02,000", line, ""]))
    if cues.count() = 0 then return "(dropped)"
    return cues[0].t
end function

' (PLAYER-007) only real tags are dropped, text in braces or between < and > stays
sub test_parseSrt_keepsTextLikeTags()
    t_eq(t_cueText("{MUSIC PLAYING}"), "{MUSIC PLAYING}", "a sound cue in braces")
    t_eq(t_cueText("{door slams} Hei!"), "{door slams} Hei!", "a sound cue before text")
    t_eq(t_cueText("I <3 you > all"), "I <3 you > all", "a heart")
    t_eq(t_cueText("3 < 5 and 7 > 4"), "3 < 5 and 7 > 4", "a comparison")
    t_eq(t_cueText("a <b and c> d"), "a <b and c> d", "a letter after < isn't enough")
    t_eq(t_cueText("<John> Hi"), "<John> Hi", "a name between < and >")
end sub

sub test_parseSrt_dropsRealTags()
    q = chr(34)
    t_eq(t_cueText("<i>a</i> <B>b</B> <u>c</u> <s>d</s>"), "a b c d", "i, b, u, s in any case")
    t_eq(t_cueText("<font color=" + q + "#ffffff" + q + " size=12>Hi</font>"), "Hi", "font with attributes")
    t_eq(t_cueText("<font face=Arial>x</FONT><br/>"), "x", "font without quotes, br")
    t_eq(t_cueText("{\an8}Sus{\i1} aici{\i0}"), "Sus aici", "ASS overrides")
    t_eq(t_cueText("{\k25}ka{\k30}ra{\pos(10,20)\fad(1,2)}"), "kara", "ASS karaoke and several in one")
    t_eq(t_cueText("{y:i}Hei {c:$0000FF}tu"), "Hei tu", "MicroDVD codes")
    t_eq(t_cueText("<v Ana Pop>Bun" + chr(259) + "</v> <c.yellow.bg_blue>x</c>"), "Bun" + chr(259) + " x", "WebVTT voice and class")
    t_eq(t_cueText("a <00:00:01.500>b <lang en-GB>c</lang>"), "a b c", "WebVTT time and lang")
    t_eq(t_cueText("{\an8}"), "(dropped)", "nothing but a tag: no cue")
end sub

' (PLAYER-008)
sub test_parseSrt_entities()
    q = chr(34)
    t_eq(t_cueText("Tom &amp; Jerry"), "Tom & Jerry", "&amp;")
    t_eq(t_cueText("a &lt;b&gt; c"), "a <b> c", "&lt; &gt;: decoded after the tags are dropped")
    t_eq(t_cueText("&quot;Hi&quot; it&#39;s it&apos;s"), q + "Hi" + q + " it's it's", "quotes")
    t_eq(t_cueText("a&nbsp;b&#160;c&#xA0;d"), "a b c d", "a no-break space is drawn as a space")
    t_eq(t_cueText("&#537;i &#x21B;ar&#X103; &#8222;"), chr(537) + "i " + chr(539) + "ar" + chr(259) + " " + chr(8222), "numeric, decimal and hex")
    t_eq(t_cueText("&amp;lt;i&amp;gt;"), "&lt;i&gt;", "decoded once only")
    t_eq(t_cueText("&lrm;Hi&rlm;"), "Hi", "direction marks aren't drawn")
    t_eq(t_cueText("&nbsp;"), "(dropped)", "nothing but a space: no cue")
end sub

sub test_parseSrt_notEntities()
    for each x in ["R&B; Q&A", "a & b; c", "&", "&;", "&#;", "&#x;", "&#xZZ;", "&#x:;", "&#12a;", "&#0;", "&#xD800;", "&#99999999999;", "&unknown;", "AT&T &", "fish &chips"]
        t_eq(t_cueText(x), x, "left as it is: " + x)
    end for
    t_eq(t_cueText("a & b &amp; c"), "a & b & c", "a bare & before an entity")
end sub

sub test_parseSrt_romanianAndBom()
    low = chr(259) + chr(226) + chr(238) + chr(537) + chr(539) + chr(351) + chr(355)
    up = chr(258) + chr(194) + chr(206) + chr(536) + chr(538) + chr(350) + chr(354)
    t_eq(t_cueText("<i>" + low + "</i> " + up), low + " " + up, "comma-below and cedilla letters")
    cues = Subs_parseSrt(chr(65279) + t_srt(["1", "00:00:01,000 --> 00:00:02,000", low + " &amp; " + up, ""]))
    t_eq(cues.count(), 1, "a file with a byte order mark")
    t_eq(cues[0].t, low + " & " + up, "its first cue has the text only")
    t_eq(t_cueText("ăâîșțşţ ĂÂÎȘȚŞŢ"), low + " " + up, "typed as UTF-8")
end sub

' (PLAYER-053) only the start of a very large file is read (the limits are given here: the real ones take the
' interpreter minutes)
sub test_parseSrt_caps()
    rows = []
    for k = 1 to 9
        rows.append([k.toStr(), "00:00:0" + k.toStr() + ",000 --> 00:00:0" + k.toStr() + ",500", "cue " + k.toStr(), "over two lines", ""])
    end for
    text = t_srt(rows)
    t_eq(Subs_parseSrt(text).count(), 9, "an ordinary file is read whole")
    t_eq(Subs_parseSrt(text, 9).count(), 9, "exactly at the limit: whole")
    cues = Subs_parseSrt(text, 4)
    t_eq(cues.count(), 4, "past the limit: the first ones")
    t_eq(cues[0].t, "cue 1" + chr(10) + "over two lines", "from the start of the file")
    t_eq(cues[3].t, "cue 4" + chr(10) + "over two lines", "the last one kept is whole")
    block = text.len() \ 9
    t_eq(Subs_parseSrt(text, 20000, block * 3).count(), 3, "nothing past the limit in characters is read")
end sub
