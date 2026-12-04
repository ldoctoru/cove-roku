' v2.0.0 LIBRARIES (Jellyfin-only): JL-1 sort, JL-2 Recently Added, Emby removal

' ---------------------------------------------------------------- JL-1 TV Date Added = newest episode
sub test_v200l_sortParam_tv()
    t_eq(LibGrid_sortParam("added", true, "tvshows"), "SortBy=DateLastContentAdded,SortName&SortOrder=Descending", "TV: newest episode first")
    t_eq(LibGrid_sortParam("added", false, "TvShows"), "SortBy=DateLastContentAdded,SortName&SortOrder=Ascending", "TV ascending, case of the type")
end sub

sub test_v200l_sortParam_other()
    t_eq(LibGrid_sortParam("added", true, "movies"), "SortBy=DateCreated,SortName&SortOrder=Descending", "films: date the title was added")
    t_eq(LibGrid_sortParam("added", true, ""), "SortBy=DateCreated,SortName&SortOrder=Descending", "mixed library")
    t_eq(LibGrid_sortParam("name", false, "tvshows"), "SortBy=SortName&SortOrder=Ascending", "name")
    t_eq(LibGrid_sortParam("year", true, "tvshows"), "SortBy=ProductionYear,PremiereDate,SortName&SortOrder=Descending", "year")
    t_eq(LibGrid_sortParam("rating", true, "movies"), "SortBy=CommunityRating,SortName&SortOrder=Descending", "rating")
end sub

sub test_v200l_recentlyAddedPath()
    path = "/Items/Latest?userId=user&Limit=100&GroupItems=true&IncludeItemTypes=Movie,Series,Episode"
    t_eq(LibGrid_recentlyAddedPath("user", false), path, "Latest uses one grouped request in server order")
    t_eq(LibGrid_recentlyAddedPath("user", true), path + "&IsPlayed=false", "Latest follows Home's hide-watched setting")
end sub

sub test_v200l_groupQuery()
    t_eq(LibGrid_groupQuery(true), "&CollapseBoxSetItems=true", "Jellyfin groups without adding BoxSet to IncludeItemTypes")
    t_eq(LibGrid_groupQuery(false), "&CollapseBoxSetItems=false", "Off overrides the server's default")
    t_eq(LibGrid_groupQuery(LibGrid_groupSaved({})), "&CollapseBoxSetItems=false", "Default is off")
end sub

sub test_v200l_recentSeeAllUnpaged()
    recent = SeeAll_request({ kind: "recent" }, { uid: "u", fields: "Fields=X" })
    t_eq(recent.path, "/Items/Latest?userId=u&Limit=100&GroupItems=true&IncludeItemTypes=Movie,Series,Episode&Fields=X", "Home See All uses grouped Latest")
    t_eq(recent.paged, false, "Latest is unpaged")
end sub

sub test_v200l_jellyfinRange()
    t_eq(MediaInfo_rangeFact({ VideoRange: "HDR", ExtendedVideoType: "DolbyVision" }), "", "Legacy range fields are ignored")
    t_eq(MediaInfo_rangeLabel({ VideoRangeType: "DOVIWithHDR10", VideoRange: "SDR" }), "Dolby Vision", "Jellyfin supplies the range")
    t_eq(MediaInfo_rangeLabel({ VideoRange: "HDR" }), "", "Legacy VideoRange alone supplies no label")
end sub
