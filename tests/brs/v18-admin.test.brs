' v1.8 ADMIN: Now Playing posters (Items.sessionPoster), Manage Server and Watch Activity rules (Admin.bs)

function v18a_srv() as object
    return { url: "http://srv:8096", id: "s1", userId: "u1" }
end function

sub test_sessionPosterEmbyEpisode()
    ' Emby BaseItemInfo of an episode: the series poster from SeriesId + SeriesPrimaryImageTag
    it = { Id: "ep1", Type: "Episode", SeriesId: "ser1", SeriesPrimaryImageTag: "st", PrimaryImageItemId: "ep1", PrimaryImageTag: "et" }
    p = Items_sessionPoster(v18a_srv(), it, 160)
    t_eq(p.url, "http://srv:8096/Items/ser1/Images/Primary?maxWidth=160&quality=85&tag=st", "episode: series poster")
    t_eq(p.source, "series", "source series")
    t_eq(p.id, "ser1", "series id")
end sub

sub test_sessionPosterEmbyFilm()
    it = { Id: "f1", Type: "Movie", PrimaryImageItemId: "f1", PrimaryImageTag: "pt" }
    p = Items_sessionPoster(v18a_srv(), it, 160)
    t_eq(p.url, "http://srv:8096/Items/f1/Images/Primary?maxWidth=160&quality=85&tag=pt", "Emby film: PrimaryImageItemId + PrimaryImageTag")
    t_eq(p.source, "primary", "source primary")
end sub

sub test_sessionPosterJellyfin()
    ' Jellyfin BaseItemDto: ImageTags.Primary on the item itself
    it = { Id: "f2", Type: "Movie", ImageTags: { Primary: "jt" } }
    t_eq(Items_sessionPoster(v18a_srv(), it, 160).url, "http://srv:8096/Items/f2/Images/Primary?maxWidth=160&quality=85&tag=jt", "Jellyfin film: Id + ImageTags.Primary")
    ' Jellyfin episode without a series tag: the episode's own picture
    ep = { Id: "e2", Type: "Episode", SeriesId: "s2", ImageTags: { Primary: "et" } }
    p = Items_sessionPoster(v18a_srv(), ep, 160)
    t_eq(p.id, "e2", "episode without series tag: its own Primary")
    ' Jellyfin episode with the series tag
    ep.SeriesPrimaryImageTag = "sp"
    t_eq(Items_sessionPoster(v18a_srv(), ep, 160).id, "s2", "Jellyfin episode: the series poster first")
end sub

sub test_sessionPosterFallbacks()
    it = { Id: "e3", Type: "Episode", SeriesId: "s3", ParentThumbItemId: "s3", ParentThumbImageTag: "tt" }
    p = Items_sessionPoster(v18a_srv(), it, 160)
    t_eq(p.url, "http://srv:8096/Items/s3/Images/Thumb?maxWidth=160&quality=85&tag=tt", "series thumb")
    it = { Id: "e4", Type: "Episode", ParentBackdropItemId: "s4", ParentBackdropImageTags: ["bt"] }
    p = Items_sessionPoster(v18a_srv(), it, 160)
    t_eq(p.url, "http://srv:8096/Items/s4/Images/Backdrop/0?maxWidth=160&quality=85&tag=bt", "series backdrop")
    t_eq(p.source, "backdrop", "source backdrop")
end sub

sub test_sessionPosterNoTag()
    p = Items_sessionPoster(v18a_srv(), { Id: "x1", Type: "Movie" }, 160)
    t_eq(p.url, "http://srv:8096/Items/x1/Images/Primary?maxWidth=160&quality=85", "no tag at all: the tagless URL")
    t_eq(p.source, "untagged", "source untagged")
    p = Items_sessionPoster(v18a_srv(), { Id: "x2", Type: "Episode", SeriesId: "s9" }, 160)
    t_eq(p.id, "s9", "episode without tags: the series id")
    t_eq(Items_sessionPoster(v18a_srv(), {}, 160).url, "", "no id: nothing")
    t_eq(Items_sessionPoster(v18a_srv(), invalid, 160).url, "", "no item: nothing")
end sub
