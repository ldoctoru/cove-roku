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
end sub

' A new title, or the same title started again (resetState: clearThumbFiles, no thumbnails), then its BIF request
function load(a as object) as object
    m.top.item = { id: a.id, title: "x" }
    m.closing = false
    clearThumbFiles()
    m.thumbs = invalid
    loadThumbs({ mediaSourceId: "s1" })
    m.tasks.push(m.bifTask)
    return { path: m.bifPath, index: m.tasks.count() - 1, gen: m.thumbGen }
end function

' The server's answer to request index, now (late or not): the file written, then the response field set
function deliver(a as object) as object
    t = m.tasks[a.index]
    tag = t.request.tag
    if a.code = 200 then writeBif(Util_toText(tag.path))
    t.response = { code: a.code, tag: tag }
    return state(Util_toText(tag.path))
end function

function state(path as string) as object
    kind = "unset"
    if m.thumbs <> invalid then kind = Util_toText(m.thumbs.kind)
    thumbPath = ""
    if m.thumbs <> invalid then thumbPath = Util_toText(m.thumbs.path)
    return { kind: kind, thumbPath: thumbPath, exists: fileExists(path), current: m.bifPath }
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
    return { uri: m.top.findNode("previewImg").uri, visible: pv.visible }
end function

' A two-frame BIF (0 s and 10 s)
sub writeBif(path as string)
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
end sub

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
