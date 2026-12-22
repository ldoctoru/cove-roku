sub test_validate_seeall()
    for each bad in [{}, {Items: "x"}, [invalid], [4], [{}], [{Id: " "}], [{Id: 1}]]
        t_ok(SeeAll_pageOf(bad) = invalid, "malformed page")
    end for
    page = SeeAll_pageOf({Items:[{Id:"blocked", OfficialRating:"R"},{Id:"ok", OfficialRating:"G"}]})
    t_eq(page.total, 0, "unknown total")
    t_eq(page.ids.count(), 2, "served before filtering")
    kept = Ratings_keepChecked({maxRating:"PG"}, page.list)
    t_eq(kept.count(), 1, "only allowed")
    t_eq(kept[0].Id, "ok", "restricted title excluded")
end sub
