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
