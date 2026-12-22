sub test_recover_shared_keys()
    sec = createObject("roRegistrySection", "Cove")
    fault = createObject("roRegistrySection", "__mockFail")
    for each op in ["writePlan","flushPlan"]
        sec.write("navtop", "old")
        sec.flush()
        fault.write(op, "fail")
        t_eq(Prefs_migrateScoped("srv"), 0, "no failed move counted")
        t_eq(sec.read("navtop"), "old", "source remains")
        fault.write("restart", "1")
        t_eq(sec.read("navtop"), "old", "restart retains source")
        sec.write("libOrder", "a,b")
        sec.flush()
        fault.write(op, "fail")
        t_eq(Prefs_libOrderKey("srv"), "libOrder", "shared fallback")
        fault.write("restart", "1")
        t_eq(sec.read("libOrder"), "a,b", "order survives restart")
    end for
end sub
