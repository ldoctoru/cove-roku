sub test_bif_ranges()
    h = [137,66,73,70,13,10,26,10,0,0,0,0,2,0,0,0,232,3,0,0]
    while h.count() < 64
        h.push(0)
    end while
    idx = [0,0,0,0,88,0,0,0,10,0,0,0,92,0,0,0,255,255,255,255,96,0,0,0]
    b = Playback_parseBif("x", h, idx, 96)
    t_eq(b.times[1], 10000, "split header and index")
    full = []
    full.append(h)
    full.append(idx)
    full.append([1,2,3,4,5,6,7,8])
    t_eq(Playback_parseBif("x", full, full, 96).offsets[2], 96, "full fixture")
    for each fault in [[16,0],[12,88],[12,87],[4,87],[20,97],[20,95]]
        old = idx[fault[0]]
        idx[fault[0]] = fault[1]
        t_ok(Playback_parseBif("x", h, idx, 96) = invalid, "invalid sentinel or range")
        idx[fault[0]] = old
    end for
    idx.pop()
    t_ok(Playback_parseBif("x", h, idx, 96) = invalid, "short index")
    h[14] = 1
    t_eq(Playback_bifCount(h), 0, "excessive frame count")
    h.pop()
    t_eq(Playback_bifCount(h), 0, "short header")
end sub
