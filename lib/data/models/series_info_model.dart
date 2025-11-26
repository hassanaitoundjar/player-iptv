class SeriesInfoModel {
  final SeriesInfo info;
  final Map<String, List<Episode>> episodes;
  final List<Season> seasons;

  SeriesInfoModel({
    required this.info,
    required this.episodes,
    required this.seasons,
  });

  factory SeriesInfoModel.fromJson(Map<String, dynamic> json) {
    Map<String, List<Episode>> episodeMap = {};
    
    if (json['episodes'] != null && json['episodes'] is Map) {
      (json['episodes'] as Map<String, dynamic>).forEach((key, value) {
        if (value is List && value.isNotEmpty) {
          episodeMap[key] = value
              .map((e) => Episode.fromJson(e))
              .toList();
        }
      });
    }

    List<Season> seasonsList = [];
    // Try both 'season' (singular) and 'seasons' (plural) - some servers use different keys
    final seasonsData = json['season'] ?? json['seasons'];
    if (seasonsData != null && seasonsData is List) {
      seasonsList = seasonsData
          .map((e) => Season.fromJson(e))
          .toList();
    }

    return SeriesInfoModel(
      info: SeriesInfo.fromJson(json['info'] ?? {}),
      episodes: episodeMap,
      seasons: seasonsList,
    );
  }
}

class SeriesInfo {
  final String name;
  final String cover;
  final String plot;
  final String cast;
  final String director;
  final String genre;
  final String releaseDate;
  final String rating;
  final String rating5based;
  final String backdropPath;
  final String youtubeTrailer;
  final String episodeRunTime;
  final String categoryId;

  SeriesInfo({
    required this.name,
    required this.cover,
    required this.plot,
    required this.cast,
    required this.director,
    required this.genre,
    required this.releaseDate,
    required this.rating,
    required this.rating5based,
    required this.backdropPath,
    required this.youtubeTrailer,
    required this.episodeRunTime,
    required this.categoryId,
  });

  factory SeriesInfo.fromJson(Map<String, dynamic> json) {
    return SeriesInfo(
      name: json['name']?.toString() ?? '',
      cover: json['cover']?.toString() ?? '',
      plot: json['plot']?.toString() ?? '',
      cast: json['cast']?.toString() ?? '',
      director: json['director']?.toString() ?? '',
      genre: json['genre']?.toString() ?? '',
      releaseDate: json['releaseDate']?.toString() ?? '',
      rating: json['rating']?.toString() ?? '0',
      rating5based: json['rating_5based']?.toString() ?? '0',
      backdropPath: json['backdrop_path']?.toString() ?? '',
      youtubeTrailer: json['youtube_trailer']?.toString() ?? '',
      episodeRunTime: json['episode_run_time']?.toString() ?? '',
      categoryId: json['category_id']?.toString() ?? '',
    );
  }

  double get ratingValue {
    try {
      return double.parse(rating5based) / 2;
    } catch (e) {
      return 0.0;
    }
  }
}

class Episode {
  final String id;
  final String episodeNum;
  final String title;
  final String containerExtension;
  final String info;
  final String customSid;
  final String added;
  final String season;
  final String directSource;

  Episode({
    required this.id,
    required this.episodeNum,
    required this.title,
    required this.containerExtension,
    required this.info,
    required this.customSid,
    required this.added,
    required this.season,
    required this.directSource,
  });

  factory Episode.fromJson(Map<String, dynamic> json) {
    return Episode(
      id: json['id']?.toString() ?? '',
      episodeNum: json['episode_num']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Episode',
      containerExtension: json['container_extension']?.toString() ?? 'mp4',
      info: json['info']?.toString() ?? '',
      customSid: json['custom_sid']?.toString() ?? '',
      added: json['added']?.toString() ?? '',
      season: json['season']?.toString() ?? '',
      directSource: json['direct_source']?.toString() ?? '',
    );
  }
}

class Season {
  final String seasonNumber;
  final String name;
  final String coverBig;
  final String episodeCount;
  final String overview;
  final String airDate;

  Season({
    required this.seasonNumber,
    required this.name,
    required this.coverBig,
    required this.episodeCount,
    required this.overview,
    required this.airDate,
  });

  factory Season.fromJson(Map<String, dynamic> json) {
    return Season(
      seasonNumber: json['season_number']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Season',
      coverBig: json['cover_big']?.toString() ?? '',
      episodeCount: json['episode_count']?.toString() ?? '0',
      overview: json['overview']?.toString() ?? '',
      airDate: json['air_date']?.toString() ?? '',
    );
  }
}

