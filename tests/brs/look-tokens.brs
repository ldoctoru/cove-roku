sub Main()
    t_begin("look-tokens")
    g = createObject("roSGNode", "LookGlobal")

    t_case("monochrome")
    look = g.callFunc("choose", { theme: "mono", background: "black" })
    t_eq([look.bgName, look.bg, look.error], ["black", "0x000000FF", "0xFF6961FF"], "the default look, one error colour")
    s = drawn()
    t_eq(s.errorIcon, "0xFF6961FF", "error icon: the mono error colour")
    t_eq(s.infoIcon, "0xFFFFFFCC", "an information icon is not an error")
    t_eq(s.message, "0xEDEDEDFF", "message in the text colour")
    t_eq([s.messageFont, s.messageSize], ["pkg:/fonts/Inter-Bold.ttf", 30], "message in Inter Bold at the size it had")
    t_eq([s.infoHead, s.infoHint], ["0xEDEDEDFF", "0xFFFFFFCC"], "Playback Info")
    t_eq([s.chapter, s.chapterTime], ["0xFFFFFFCC", "0xFFFFFFCC"], "a chapter at rest")
    t_eq([s.chapterLit, s.chapterLitTime], ["0x000000FF", "0x000000B3"], "a focused chapter: black on white")
    t_eq([s.menuBed, s.menuHead, s.menuSub], ["0x1C1C1CFF", "0xEDEDEDFF", "0xEDEDED99"], "options menu")
    t_eq([s.filterBed, s.filterDim], ["0x1C1C1CFF", "0x00000078"], "Filters panel")

    t_case("navy")
    look = g.callFunc("choose", { theme: "navy", background: "plum" })
    t_eq([look.uiTheme, look.bgName, look.savedBackground, look.bg], ["navy", "deepnavy", "plum", "0x08121FFF"], "Navy and its page")
    t_eq([look.text, look.text1, look.text2], ["0xF7FAFCFF", "0xF7FAFCFF", "0xB7C7D7FF"], "Navy's text")
    t_eq([look.onFocus, look.focusFill, look.controlFill, look.placeholder], ["0x08121FFF", "0xFFFFFFFF", "0x233245FF", "0x122133FF"], "Navy's controls")
    t_eq(look.error, "0xFF6961FF", "the same error colour")
    c = g.callFunc("shades")
    t_eq([c.mono.navy, c.mono.selection, c.mono.progress.fill], [true, "0x76EBD3FF", "0x76EBD3FF"], "the teal accent")
    t_eq(c.tones.sidePlayer, "0x122133F5", "Navy's player panel")
    s = drawn()
    t_eq([s.message, s.errorIcon], ["0xFFFFFFFF", "0xFF6961FF"], "error panel")
    t_eq([s.infoHead, s.infoHint], ["0xFFFFFFFF", "0xFFFFFFDD"], "Playback Info")
    t_eq([s.chapterLit, s.chapterLitTime], ["0x111111FF", "0x111111B3"], "a focused chapter")
    t_eq([s.menuBed, s.menuHead, s.menuSub], ["0x1C1C1EFF", "0xFFFFFFEB", "0xFFFFFF9E"], "options menu")
    t_eq(s.filterBed, "0x202024FF", "Filters panel")

    t_case("backgrounds")
    pages = { black: "0x000000FF", charcoal: "0x1C1C1CFF", navy: "0x0A122BFF", plum: "0x1F0D26FF", forest: "0x303030FF" }
    for each id in pages
        look = g.callFunc("choose", { theme: "mono", background: id })
        t_eq([look.uiTheme, look.bgName, look.bg, look.panel], ["mono", id, pages[id], "pkg:/images/ui/panel_r27_" + id + ".9.png"], id)
    end for
    t_eq(look.text, "0xEDEDEDFF", "a background changes the page, not the text")
    t_eq(g.callFunc("shades").mono.navy, false, "and not the accent")
    t_end()
end sub

' What the deployed panels paint under the theme in use (a new node each time, as a page opened after Settings)
function drawn() as object
    out = {}
    p = createObject("roSGNode", "ErrorPanel")
    p.message = "Couldn't load the list."
    p.icon = "info"
    p.buttons = [{ id: "retry", label: "Try Again" }]
    out.infoIcon = p.getChild(0).getChild(0).blendColor
    p = createObject("roSGNode", "ErrorPanel")
    p.message = "Couldn't load the list."
    p.icon = "error"
    p.buttons = [{ id: "retry", label: "Try Again" }]
    body = p.getChild(0)
    out.errorIcon = body.getChild(0).blendColor
    out.message = body.getChild(1).color
    out.messageFont = body.getChild(1).font.uri
    out.messageSize = body.getChild(1).font.size
    inf = createObject("roSGNode", "PlaybackInfoOverlay")
    out.infoHead = inf.getChild(1).color
    out.infoHint = inf.getChild(2).color
    ch = createObject("roSGNode", "ChapterItem")
    c = createObject("roSGNode", "ContentNode")
    c.title = "Opening"
    c.description = "0:00"
    ch.itemContent = c
    out.chapter = ch.getChild(3).color
    out.chapterTime = ch.getChild(4).color
    ch.listHasFocus = true
    ch.focusPercent = 1.0
    out.chapterLit = ch.getChild(3).color
    out.chapterLitTime = ch.getChild(4).color
    menu = createObject("roSGNode", "DetailsMenu").getChild(0)
    out.menuBed = menu.getChild(0).blendColor
    out.menuHead = menu.getChild(1).getChild(1).color
    out.menuSub = menu.getChild(1).getChild(2).color
    f = createObject("roSGNode", "FilterPanel")
    out.filterDim = f.getChild(0).color
    out.filterBed = f.getChild(1).getChild(0).blendColor
    return out
end function
