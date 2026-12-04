sub test_subtitleDownloadRecoversFromMissingFile()
    server = { url: "http://nas:8096", token: "test-token" }
    req = SubtitleCache_downloadRequest(server, "source", { itemId: "item", index: 1, cacheKey: "test-missing", kind: "subProbe" })
    task = { request: req }
    m.subtitleFetches = []
    loadSubtitle(task, t_missingSubtitleDownload)

    t_eq(m.subtitleFetches.count(), 2, "missing download file triggers a text fetch")
    t_ok(m.subtitleFetches[0].saveTo <> invalid, "first attempt downloads raw bytes")
    t_eq(m.subtitleFetches[1].saveTo, invalid, "fallback fetch does not depend on a file")
    t_ok(Api_tokenInRequest(m.subtitleFetches[1]), "fallback keeps authentication")
    t_eq(m.subtitleFetches[1].url, "http://nas:8096/Videos/item/source/Subtitles/1/Stream.srt", "fallback keeps the subtitle route")
    t_eq(task.response.cueCount, 2, "both cues are parsed")
    t_eq(task.cues[1].t, "Bună seara", "Romanian UTF-8 reaches the renderer")
    t_eq(task.response.savedTo, req.cacheTo, "working text is cached for the warm-download handoff")
    t_eq(task.response.text, invalid, "response carries only metadata")
end sub

function t_missingSubtitleDownload(req as object) as object
    snapshot = {}
    snapshot.append(req)
    m.subtitleFetches.push(snapshot)
    if req.saveTo <> invalid then return { code: 200, tag: req.tag }
    nl = chr(10)
    srt = ["1", "00:00:01,000 --> 00:00:02,000", "Hello", "", "2", "00:00:03,000 --> 00:00:04,000", "Bună seara"].join(nl)
    return { code: 200, tag: req.tag, text: srt }
end function

sub test_subtitleTaskParsesUtf8AndWindows1250Files()
    for each sample in [
        { encoding: "UTF-8", hex: "42756EC48320C89969", expected: "Bună și" }
        { encoding: "Windows-1250", hex: "42756EE320BA69", expected: "Bună și" }
    ]
        path = "tmp:/subtitle-encoding-test.srt"
        bytes = CreateObject("roByteArray")
        bytes.fromHexString("310A30303A30303A30312C303030202D2D3E2030303A30303A30322C3030300A" + sample.hex + "0A")
        t_ok(bytes.writeFile(path), sample.encoding + " fixture written")
        task = { request: { readFrom: path, tag: { kind: "subProbe" } } }
        loadSubtitle(task)
        DeleteFile(path)
        t_eq(task.response.cueCount, 1, sample.encoding + " cue parsed")
        if task.response.cueCount = 1
            t_eq(task.cues[0].t, sample.expected, sample.encoding + " cue has the expected non-empty text")
        end if
    end for
end sub
