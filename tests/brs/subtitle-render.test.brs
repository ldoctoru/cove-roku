sub test_subtitleCueReachesRenderedLabel()
    observer = CreateObject("roSGNode", "SubtitleRenderObserver")
    layer = observer.findNode("layer")
    nl = Chr(10)
    cues = Subs_parseSrt("1" + nl + "00:00:01,000 --> 00:00:03,000" + nl + "Bună seara")
    source = CreateObject("roSGNode", "ContentNode")
    source.addField("cues", "array", false)
    source.cues = cues
    layer.cueSource = source
    t_eq(source.cues.count(), 0, "the layer consumes the task's cue list")
    layer.position = 2.0
    t_eq(layer.shownCue, 0, "the active cue is reported")
    t_ok(layer.getChildCount() > 0, "the layer has a rendered child")
    label = layer.getChild(layer.getChildCount() - 1)
    t_eq(label.text, "Bună seara", "the foreground label receives the active cue text")
    t_eq(observer.textAtNotification, "Bună seara", "the label already has text when the cue is reported")
    layer.position = 3.0
    t_eq(layer.getChildCount(), 0, "expired text leaves the overlay")
end sub
