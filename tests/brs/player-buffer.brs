' (review19 PR7 round 1) The scrubber's buffer, run by tests/scripts/player-look.test.js on the DEPLOYED PlayerScreen
' subs (player-buffer-page.brs): drawn from the Video node's downloadedSegment (successful video / mux segments only,
' SegStart s + SegDuration ms on the stream's own timeline, the position's), hidden while unknown, owned by the stream
' and the jump that started it (a late segment of the old position or the old stream never draws), never from
' streamingSegment, whose subtitle diagnostics run as before. 1000 s title: 1744 px, so x = Int(1744 * t / 1000).
sub Main()
    t_begin("player-buffer")
    t_case("downloaded_segments_draw_the_buffer")
    t_pb_downloaded()
    t_case("seek_and_late_old_position_segments")
    t_pb_seek()
    t_case("stream_replaced_hls_to_direct_play_and_back")
    t_pb_replace()
    t_case("streaming_segment_keeps_subtitle_sync_and_draws_nothing")
    t_pb_streaming()
    t_case("same_position_hls_ownership")
    p = t_pb_page()
    p.callFunc("feed", { own: { from: 100.0, live: true, id: "old" }, position: 100.0, duration: 1000.0 })
    p.callFunc("feed", { own: { from: 100.0, live: false } })
    p.callFunc("feed", { own: { from: 100.0, live: true, id: "new" } })
    old = t_pb_seg(98.0, 6000)
    old.SegUrl = "main.ts?PlaySessionId=old"
    r = p.callFunc("feed", { seg: old })
    t_eq(r.buffer, 0, "old stream covers target")
    r = p.callFunc("feed", { seg: t_pb_seg(98.0, 6000) })
    t_eq(r.buffer, 0, "ambiguous segment")
    current = t_pb_seg(98.0, 6000)
    current.SegUrl = "main.ts?PlaySessionId=new"
    r = p.callFunc("feed", { seg: current })
    t_eq(r.bufEnd, 104.0, "verified new stream")
    old.SegStart = 104.0
    r = p.callFunc("feed", { seg: old })
    t_eq(r.bufEnd, 104.0, "old stream cannot extend new range")
    t_case("cached_seek_reanchor")
    p.callFunc("feed", { jump: 100.0, position: 100.0 })
    p.callFunc("feed", { position: 109.0, landed: true })
    current.SegStart = 108.0
    r = p.callFunc("feed", { seg: current })
    t_eq(r.bufEnd, 114.0, "range covering advancing playback")
    p.callFunc("feed", { jump: 100.0, position: 100.0 })
    current = t_pb_seg(110.0, 6000)
    current.SegUrl = "main.ts?PlaySessionId=new"
    r = p.callFunc("feed", { seg: current })
    t_eq(r.buffer, 0, "future range hidden")
    r = p.callFunc("feed", { position: 111.0, landed: true })
    t_eq(r.bufEnd, 116.0, "playback reaches cached range")
    t_end()
end sub

function t_pb_page() as object
    return createObject("roSGNode", "PlayerBufferPage")
end function

function t_pb_seg(start as float, ms as dynamic) as object
    return { Status: 0, SegType: 0, SegStart: start, SegDuration: ms, SegSequence: 1, SegUrl: "hls1/main/1.ts", BitrateBPS: 8000000 }
end function

sub t_pb_downloaded()
    p = t_pb_page()
    r = p.callFunc("feed", { own: { from: 100.0, live: true }, position: 100.0, duration: 1000.0 })
    t_eq(r.buffer, 0, "nothing downloaded yet: hidden")
    r = p.callFunc("feed", { seg: t_pb_seg(98.0, 6000) })
    t_eq(r.bufEnd, 104.0, "the segment's end: SegStart + SegDuration ms")
    t_eq(r.buffer, 181, "drawn to 104 s")
    r = p.callFunc("feed", { seg: t_pb_seg(104.0, 6000) })
    t_eq(r.buffer, 191, "the next segment: 110 s")
    r = p.callFunc("feed", { seg: t_pb_seg(110.0, "6000") })
    t_eq(r.buffer, 202, "a duration given as text, in ms (116 s, not 6110 s)")
    bad = t_pb_seg(116.0, 6000)
    bad.Status = 3
    r = p.callFunc("feed", { seg: bad })
    t_eq(r.buffer, 202, "a failed download: unchanged")
    audio = t_pb_seg(116.0, 6000)
    audio.SegType = 1
    r = p.callFunc("feed", { seg: audio })
    t_eq(r.buffer, 202, "an audio segment: unchanged")
    r = p.callFunc("feed", { seg: { Status: 0, SegType: 2, SegStart: 116.0 } })
    t_eq(r.buffer, 202, "no duration: unchanged")
    video = t_pb_seg(116.0, 6000)
    video.SegType = 2
    r = p.callFunc("feed", { seg: video })
    t_eq(r.buffer, 212, "a video segment counts (122 s)")
    r = p.callFunc("feed", { position: 130.0 })
    t_eq(r.buffer, 0, "played past the buffer: none")
end sub

sub t_pb_seek()
    p = t_pb_page()
    p.callFunc("feed", { own: { from: 100.0, live: true }, position: 100.0, duration: 1000.0 })
    p.callFunc("feed", { seg: t_pb_seg(98.0, 6000) })
    r = p.callFunc("feed", { seg: t_pb_seg(104.0, 6000) })
    t_eq(r.buffer, 191, "buffered to 110 s")
    r = p.callFunc("feed", { jump: 50.0, position: 50.0 })
    t_eq(r.buffer, 0, "a seek back: the old buffer goes at once")
    r = p.callFunc("feed", { seg: t_pb_seg(110.0, 6000) })
    t_eq(r.buffer, 0, "a late segment of the old position: never drawn")
    r = p.callFunc("feed", { seg: t_pb_seg(48.0, 6000) })
    t_eq(r.buffer, 94, "the new position's segment: 54 s")
    r = p.callFunc("feed", { jump: 400.0, position: 400.0 })
    t_eq(r.buffer, 0, "a seek forward: hidden until known")
    r = p.callFunc("feed", { seg: t_pb_seg(54.0, 6000) })
    t_eq(r.buffer, 0, "the earlier position's late segment: never drawn")
    r = p.callFunc("feed", { seg: t_pb_seg(396.0, 6000) })
    t_eq(r.buffer, 701, "the new position's: 402 s")
end sub

sub t_pb_replace()
    p = t_pb_page()
    p.callFunc("feed", { own: { from: 100.0, live: true }, position: 100.0, duration: 1000.0 })
    r = p.callFunc("feed", { seg: t_pb_seg(98.0, 6000) })
    t_eq(r.buffer, 181, "the HLS stream's buffer")
    r = p.callFunc("feed", { own: { from: 100.0, live: false } })
    t_eq(r.buffer, 0, "another stream (Direct Play): the HLS buffer goes")
    r = p.callFunc("feed", { seg: t_pb_seg(104.0, 6000) })
    t_eq(r.buffer, 0, "a late HLS segment after the switch: never drawn")
    r = p.callFunc("feed", { seg: t_pb_seg(98.0, 6000) })
    t_eq(r.buffer, 0, "not even one covering the position: Direct Play has no segments")
    r = p.callFunc("feed", { jump: 300.0, position: 300.0 })
    r = p.callFunc("feed", { seg: t_pb_seg(298.0, 6000) })
    t_eq(r.buffer, 0, "a seek in Direct Play keeps it unknown")
    r = p.callFunc("feed", { own: { from: 300.0, live: true, id: "new" } })
    t_eq(r.buffer, 0, "a new HLS stream: unknown until its first segment")
    current = t_pb_seg(298.0, 6000)
    current.SegUrl = "main.ts?PlaySessionId=new"
    r = p.callFunc("feed", { seg: current })
    t_eq(r.buffer, 530, "its own segment: 304 s")
end sub

sub t_pb_streaming()
    p = t_pb_page()
    p.callFunc("feed", { own: { from: 200.0, live: true }, jump: 200.0, position: 200.0, duration: 1000.0 })
    r = p.callFunc("feed", { seg: t_pb_seg(198.0, 6000) })
    t_eq(r.buffer, 355, "buffered to 204 s")
    r = p.callFunc("feed", { streaming: { segStart: 600, segType: 2, segSequence: 3, segUrl: "hls1/main/3.ts" } })
    t_eq(r.buffer, 355, "streamingSegment (the segment's start, not a download end) draws nothing")
    t_eq(r.segSince, 1, "its subtitle sync diagnostics still run")
end sub
