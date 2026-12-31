' The deployed openPlaybackInfo and applyAdmin of DetailsScreen, run by tests/scripts/private-details.test.js: the
' file's path is for administrators only, the rest of the panel is for everyone.
sub Main()
    t_begin("playback-info-path")
    t_case("a regular user")
    text = t_info(false, "", "/media/films/a.mkv", "")
    t_eq(text.instr("/media"), -1, "no path")
    t_eq(text.instr("File:"), -1, "no File line")
    t_ok(text.instr("Container: MKV") >= 0, "the container stays")
    t_ok(text.instr("Video: ") >= 0, "the video stays")
    t_ok(text.instr("Audio: ") >= 0, "the audio stays")

    t_case("a regular user, the path only on the item")
    t_eq(t_info(false, "", "", "/media/films/b.mkv").instr("/media"), -1, "no path")

    t_case("an administrator")
    text = t_info(true, "", "/media/films/a.mkv", "")
    t_ok(text.instr("File: /media/films/a.mkv") = 0, "the path first")
    t_ok(text.instr("Container: MKV") >= 0, "then the container")

    t_case("an administrator, the path only on the item")
    t_ok(t_info(true, "", "", "/media/films/b.mkv").instr("File: /media/films/b.mkv") = 0, "the item's path")

    t_case("an administrator with a rating limit counts as a regular user, as in About")
    t_eq(t_info(true, "PG", "/media/films/a.mkv", "").instr("/media"), -1, "no path")
    t_end()
end sub

function t_info(admin as boolean, maxRating as string, sourcePath as string, itemPath as string) as string
    src = { Id: "s1", Path: sourcePath, Container: "mkv", MediaStreams: [{ Type: "Video", Index: 0, Codec: "h264", Width: 1920, Height: 1080 }, { Type: "Audio", Index: 1, Codec: "aac", Channels: 2 }] }
    m.top = { server: { id: "srv", maxRating: maxRating }, appendChild: t_noop }
    m.item = { Id: "i1", Path: itemPath, MediaSources: [src] }
    m.opts = { sourceId: "s1" }
    m.tracks = invalid
    m.textPanel = invalid
    m.isAdmin = false
    applyAdmin(admin)
    openPlaybackInfo()
    return m.textPanel.text
end function

function t_panel() as object
    return { heading: "", text: "", observeField: t_observe, setFocus: t_noop }
end function

function t_noop(x as dynamic) as boolean
    return true
end function

function t_observe(name as string, handler as string) as boolean
    return true
end function

sub showAbout(it as object)
end sub

function effectiveAudio() as integer
    return -1
end function
