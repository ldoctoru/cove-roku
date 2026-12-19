' A stand-in LabelList (the brs interpreter has none) for tests that create the real Picker: its fields only
' (instant-resume.test.js names them), focusable so the Picker can hand it the remote.
sub init()
    m.top.focusable = true
end sub
