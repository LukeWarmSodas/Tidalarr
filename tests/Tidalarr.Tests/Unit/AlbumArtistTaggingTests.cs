using Lidarr.Plugin.Abstractions.Models;
using Tidalarr.Core.Mappers;
using Tidalarr.Core.Models;

namespace Tidalarr.Tests.Unit;

/// <summary>
/// ALBUMARTIST is written from <see cref="StreamingTrack.Album"/>.Artist.Name. It must be the same on
/// every track of a release, otherwise Lidarr splits the album on import (e.g. Steve Lacy's
/// "Gemini Rights", where "Sunshine" features Fousheé).
/// </summary>
public class AlbumArtistTaggingTests
{
    private readonly TidalModelMapper _mapper = new();

    private static TidalTrackInfo Track(string id, params string[] artists) => new(
        Id: id,
        Title: $"Track {id}",
        Artists: artists,
        AlbumId: "album-1",
        AlbumTitle: "Gemini Rights",
        TrackNumber: 1,
        Duration: 180,
        Quality: TidalQuality.Lossless,
        IsAvailable: true,
        ReleaseDate: new DateTime(2022, 7, 15),
        PrimaryArtistId: 1);

    private static TidalAlbumInfo Album(params string[] artists) => new(
        Id: "album-1",
        Title: "Gemini Rights",
        Artists: artists,
        Tracks: [],
        AvailableQualities: [TidalQuality.Lossless],
        ReleaseDate: new DateTime(2022, 7, 15),
        CoverArtId: string.Empty,
        IsAvailable: true,
        PrimaryArtistId: 1);

    [Fact]
    public void FeaturedTrack_WithoutAlbumContext_UsesPrimaryTrackArtistAsAlbumArtist()
    {
        StreamingTrack st = _mapper.ToStreamingTrack(Track("t2", "Steve Lacy", "Fousheé"));

        Assert.Equal("Steve Lacy, Fousheé", st.Artist.Name);
        Assert.Equal("Steve Lacy", st.Album.Artist.Name);
    }

    [Fact]
    public void FeaturedTrack_WithAlbumContext_UsesAlbumPrimaryArtist()
    {
        TidalAlbumInfo album = Album("Steve Lacy");

        StreamingTrack solo = _mapper.ToStreamingTrack(Track("t1", "Steve Lacy"), album);
        StreamingTrack featured = _mapper.ToStreamingTrack(Track("t2", "Steve Lacy", "Fousheé"), album);

        Assert.Equal("Steve Lacy, Fousheé", featured.Artist.Name);
        Assert.Equal("Steve Lacy", featured.Album.Artist.Name);
        Assert.Equal(solo.Album.Artist.Name, featured.Album.Artist.Name);
        Assert.Equal("Gemini Rights", featured.Album.Title);
    }

    [Fact]
    public void AlbumWithSeveralArtists_UsesFirstAsAlbumArtist_AndKeepsOthersAsAdditional()
    {
        TidalAlbumInfo album = Album("Artist A", "Artist B");

        StreamingTrack st = _mapper.ToStreamingTrack(Track("t1", "Artist B", "Artist C"), album);

        Assert.Equal("Artist A", st.Album.Artist.Name);
        Assert.Equal(["Artist B"], st.Album.AdditionalArtists.Select(a => a.Name));
    }

    [Fact]
    public void AlbumContextForADifferentAlbum_IsIgnored()
    {
        TidalAlbumInfo other = Album("Someone Else") with { Id = "album-2" };

        StreamingTrack st = _mapper.ToStreamingTrack(Track("t2", "Steve Lacy", "Fousheé"), other);

        Assert.Equal("album-1", st.Album.Id);
        Assert.Equal("Steve Lacy", st.Album.Artist.Name);
    }

    [Fact]
    public void ToStreamingTracks_GivesEveryTrackTheSameAlbumArtist()
    {
        TidalAlbumInfo album = Album("Steve Lacy") with
        {
            Tracks = [Track("t1", "Steve Lacy"), Track("t2", "Steve Lacy", "Fousheé"), Track("t3", "Steve Lacy")]
        };

        List<StreamingTrack> tracks = _mapper.ToStreamingTracks(album);

        Assert.All(tracks, t => Assert.Equal("Steve Lacy", t.Album.Artist.Name));
    }
}
