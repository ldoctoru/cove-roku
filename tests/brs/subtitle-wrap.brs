' (PLAYER-052) wrapLine of the deployed SubtitleLayer, every character 20 px wide (the test's measure)
sub Main()
    t_begin("subtitle wrap")
    m.probe = CreateObject("roSGNode", "Label")

    t_case("lines that already fit or break at spaces")
    t_eq(wrapLine("Hello there", 400), ["Hello there"], "fits")
    t_eq(wrapLine("aaaa bbbb cccc", 200), ["aaaa bbbb", "cccc"], "at a space")
    t_eq(wrapLine("", 200), [""], "empty")

    t_case("a word wider than the line")
    t_eq(wrapLine("abcdefghijklmnopqrstuvwxy", 200), ["abcdefghij", "klmnopqrst", "uvwxy"], "broken where the line is full")
    t_eq(wrapLine("abcdefghij", 200), ["abcdefghij"], "exactly the line")
    t_eq(wrapLine("Oh abcdefghijklm no", 200), ["Oh", "abcdefghij", "klm no"], "words around it keep their order")
    t_eq(wrapLine("ab", 10), ["a", "b"], "never less than a character a line")

    t_case("Romanian letters")
    ro = "șțăâîşţȘȚĂÂÎ"
    t_eq(wrapLine(ro, 200), ["șțăâîşţȘȚĂ", "ÂÎ"], "counted as characters, none cut")

    t_end()
end sub
