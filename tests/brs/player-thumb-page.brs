' (review19 PR7) A player page for tests/brs/player-thumb.brs (component PlayerThumbPage): the DEPLOYED PlayerScreen
' loadThumbs, onResponse, onBif, clearThumbFiles, showPreview and releasePreview run here, under the deployed osd group
' (the seek preview). ApiTask is a stand-in (fields only): an answer is delivered by setting its response field, so
' the real observer (onResponse) gets it, late, as on the device.

sub init()
    m.top.item = { id: "i1", title: "Harbour Lights" }
    m.top.server = { url: "https://emby.example.com", userId: "u1", token: "tk", type: "emby" }
    m.pending = []
    m.tasks = []
    m.thumbFiles = {}
    m.thumbs = invalid
    m.thumbShown = -1
    m.bifTask = invalid
    m.bifPath = ""
    m.closing = false
    m.seekTarget = -1.0
    m.info = invalid
    m.thumbStream = invalid
    m.thumbSource = ""
    m.thumbTimer = m.top.createChild("Group")
    m.thumbTimer.addFields({ control: "" })
    m.opts = { sourceId: "" }
end sub

' (round 1) A title starts (resetState's thumbnail part): no thumbnails, no deferred download
sub newTitle(id as string)
    m.top.item = { id: id, title: "x" }
    m.closing = false
    clearThumbFiles()
    m.thumbs = invalid
    m.thumbStream = invalid
    m.thumbSource = ""
end sub

' (round 1) A stream answer of the title playing (onStream's seek thumbnail part, thumbsForStream): a = { server
' ("emby" / "jellyfin"), info, asked (the version asked for), source (the version the server sent), start (the
' deferred BIF download starts now: the timer or the first seek) }
function stream(a as object) as object
    m.top.server = { url: "https://" + a.server + ".example.com", userId: "u1", token: "tk", type: a.server }
    if a.info <> invalid then m.info = a.info
    if a.asked <> invalid then m.opts.sourceId = a.asked
    before = m.bifTask
    thumbsForStream({ mediaSourceId: a.source })
    if a.start = true then startDeferredThumbs()
    out = state(m.bifPath)
    out.newTask = false
    if m.bifTask <> invalid
        if before = invalid or not m.bifTask.isSameNode(before)
            m.tasks.push(m.bifTask)
            out.newTask = true
        end if
    end if
    out.index = m.tasks.count() - 1
    out.deferred = m.thumbStream <> invalid
    out.tiles = ""
    if m.thumbs <> invalid and m.thumbs.kind = "tiles" then out.tiles = Util_toText(m.thumbs.url) + "0" + Util_toText(m.thumbs.query)
    return out
end function

' A new title, or the same title started again (resetState: clearThumbFiles, no thumbnails), then its BIF request
function load(a as object) as object
    m.top.item = { id: a.id, title: "x" }
    m.top.server = { url: "https://emby.example.com", userId: "u1", token: "tk", type: "emby" }
    m.closing = false
    clearThumbFiles()
    m.thumbs = invalid
    m.thumbStream = invalid
    loadThumbs({ mediaSourceId: "s1" })
    m.tasks.push(m.bifTask)
    return { path: m.bifPath, index: m.tasks.count() - 1, gen: m.thumbGen }
end function

' The server's answer to request index, now (late or not): the file written, then the response field set
function deliver(a as object) as object
    t = m.tasks[a.index]
    tag = t.request.tag
    frames = invalid
    if a.code = 200 and t.request.parse = "bif" then frames = writeBif(Util_toText(tag.path))
    t.response = { code: a.code, tag: tag, bif: frames }
    return state(Util_toText(tag.path))
end function

function state(path as string) as object
    kind = "unset"
    if m.thumbs <> invalid then kind = Util_toText(m.thumbs.kind)
    thumbPath = ""
    if m.thumbs <> invalid then thumbPath = Util_toText(m.thumbs.path)
    return { kind: kind, thumbPath: thumbPath, exists: fileExists(path), current: m.bifPath, gen: m.thumbGen }
end function

function fileExists(path as string) as boolean
    if path = "" then return false
    b = createObject("roByteArray")
    return b.readFile(path)
end function

' Back / a Home reset: close() sets closing and clears the thumbnail files
sub leave()
    m.closing = true
    clearThumbFiles()
end sub

' A scrub to at (thumbs: Jellyfin tiles given here), or at < 0 for the controls hidden / the jump done
function seek(a as object) as object
    if a.tiles <> invalid then m.thumbs = a.tiles
    m.seekTarget = a.at
    showPreview(a.at, 500)
    pv = m.top.findNode("preview")
    return { uri: m.top.findNode("previewImg").uri, visible: pv.visible, clock: m.top.findNode("previewTime").text, picture: m.top.findNode("previewClip").visible }
end function

' A two-frame BIF (0 s and 10 s)
function writeBif(path as string) as dynamic
    b = createObject("roByteArray")
    for i = 0 to 63
        b.push(0)
    end for
    magic = [&h89, &h42, &h49, &h46, &h0D, &h0A, &h1A, &h0A]
    for i = 0 to 7
        b[i] = magic[i]
    end for
    b[12] = 2
    b[16] = &hE8
    b[17] = 3
    for each e in [[0, 88], [10, 92], [-1, 96]]
        pushLe32(b, e[0])
        pushLe32(b, e[1])
    end for
    for i = 0 to 7
        b.push(65 + i)
    end for
    b.writeFile(path)
    return Playback_parseBif(path, b, b, b.count())
end function

sub pushLe32(b as object, v as integer)
    if v = -1
        for i = 0 to 3
            b.push(255)
        end for
        return
    end if
    b.push(v mod 256)
    b.push((v \ 256) mod 256)
    b.push((v \ 65536) mod 256)
    b.push(v \ 16777216)
end sub

' (v1.22.0 B6) The frame file of BIF frame i made unwritable (a folder in its place), or writable again; how many frames
' the player counts as cached
sub blockFrame(a as object)
    f = "tmp:/cove_th" + m.thumbGen.toStr() + "_" + a.i.toStr() + ".jpg"
    if a.block
        CreateDirectory(f)
    else
        DeleteDirectory(f)
    end if
end sub

function cachedFrames() as integer
    return m.thumbFiles.count()
end function

' (PLAYER-012) A BIF of n frames (one every 10 s, 8 bytes each) loaded for the title
sub longBif(n as integer)
    path = "tmp:/cove-long-test.bif"
    b = createObject("roByteArray")
    times = []
    offsets = []
    for i = 0 to n
        times.push(i * 10000)
        offsets.push(i * 8)
        if i < n
            for k = 1 to 8
                b.push(i mod 256)
            end for
        end if
    end for
    b.writeFile(path)
    m.thumbs = { kind: "bif", path: path, times: times, offsets: offsets }
    m.thumbShown = -1
end sub

' (PLAYER-012) How many of the first n frame files are in tmp:
function framesOnDisk(n as integer) as integer
    c = 0
    for i = 0 to n - 1
        if fileExists("tmp:/cove_th" + m.thumbGen.toStr() + "_" + i.toStr() + ".jpg") then c = c + 1
    end for
    return c
end function
