' (review19 PR7 round 1) A player page for tests/brs/player-buffer.brs (component PlayerBufferPage), under the deployed
' osd group: the DEPLOYED PlayerScreen watchBuffer, onDownloadedSeg, ownBuffer, noteJump, onStreamSeg and updateBar
' run here. The Video node is a stand-in Group with the Roku fields the subs read (position, duration, state,
' downloadedSegment, streamingSegment): setting downloadedSegment fires the real observer (onDownloadedSeg), as the
' Roku does when a segment download ends.

sub init()
    m.video = m.top.createChild("Group")
    m.video.addFields({ state: "playing", position: 0.0, duration: 0.0, downloadedSegment: {}, streamingSegment: {} })
    m.sdWall = createObject("roTimespan")
    resetSubSync()
    m.subsOn = false
    m.seekTarget = -1.0
    m.osdShown = true
    m.area = "row"
    m.picker = invalid
    m.lineH = 0
    m.tickDur = -1.0
    m.info = invalid
    m.thumbs = invalid
    m.bufEnd = -1.0
    m.bufFrom = 0.0
    m.bufLive = false
    m.bufSessions = {}
    m.top.item = { id: "i1" }
    m.top.server = { url: "https://jf.example.com", userId: "u1", token: "tk", type: "jellyfin" }
    watchBuffer()
end sub

sub showPreview(atSec as float, x as integer)
end sub
function endsAtClock(remain as float) as string
    return ""
end function

' a = { own: { from, live } (a new stream: onStream / start), jump (a seek's target), seg (a downloaded segment),
' streaming (a streamingSegment, the subtitle diagnostics' field), position, duration }; then the scrubber drawn
function feed(a as object) as object
    if a.own <> invalid
        m.session = { playSessionId: a.own.id }
        ownBuffer(a.own.from, a.own.live)
    end if
    if a.landed = true then m.subJump = invalid
    if a.jump <> invalid then noteJump(a.jump)
    if a.seg <> invalid then m.video.downloadedSegment = a.seg
    if a.streaming <> invalid
        m.video.streamingSegment = a.streaming
        onStreamSeg()
    end if
    if a.duration <> invalid then m.video.duration = a.duration
    if a.position <> invalid then m.video.position = a.position
    updateBar(m.video.position)
    return { buffer: m.top.findNode("buffer").width, bufEnd: m.bufEnd, segSince: m.sd.segSince }
end function
