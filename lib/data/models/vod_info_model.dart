class VodInfoModel {
  final Info info;
  final MovieData movieData;

  VodInfoModel({
    required this.info,
    required this.movieData,
  });

  factory VodInfoModel.fromJson(Map<String, dynamic> json) {
    return VodInfoModel(
      info: Info.fromJson(json['info'] ?? {}),
      movieData: MovieData.fromJson(json['movie_data'] ?? {}),
    );
  }
}

class Info {
  final String kinopoiskUrl;
  final String tmdbId;
  final String name;
  final String o_name;
  final String coverBig;
  final String movieImage;
  final String releasedate;
  final String youtubeTrailer;
  final String director;
  final String actors;
  final String cast;
  final String description;
  final String plot;
  final String age;
  final String mpaaRating;
  final String ratingCountKinopoisk;
  final String country;
  final String genre;
  final String backdropPath;
  final String duration;
  final String durationSecs;
  final String video;
  final String audio;
  final String rating;

  Info({
    required this.kinopoiskUrl,
    required this.tmdbId,
    required this.name,
    required this.o_name,
    required this.coverBig,
    required this.movieImage,
    required this.releasedate,
    required this.youtubeTrailer,
    required this.director,
    required this.actors,
    required this.cast,
    required this.description,
    required this.plot,
    required this.age,
    required this.mpaaRating,
    required this.ratingCountKinopoisk,
    required this.country,
    required this.genre,
    required this.backdropPath,
    required this.duration,
    required this.durationSecs,
    required this.video,
    required this.audio,
    required this.rating,
  });

  factory Info.fromJson(Map<String, dynamic> json) {
    return Info(
      kinopoiskUrl: json['kinopoisk_url']?.toString() ?? '',
      tmdbId: json['tmdb_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      o_name: json['o_name']?.toString() ?? '',
      coverBig: json['cover_big']?.toString() ?? '',
      movieImage: json['movie_image']?.toString() ?? '',
      releasedate: json['releasedate']?.toString() ?? '',
      youtubeTrailer: json['youtube_trailer']?.toString() ?? '',
      director: json['director']?.toString() ?? '',
      actors: json['actors']?.toString() ?? '',
      cast: json['cast']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      plot: json['plot']?.toString() ?? '',
      age: json['age']?.toString() ?? '',
      mpaaRating: json['mpaa_rating']?.toString() ?? '',
      ratingCountKinopoisk: json['rating_count_kinopoisk']?.toString() ?? '',
      country: json['country']?.toString() ?? '',
      genre: json['genre']?.toString() ?? '',
      backdropPath: json['backdrop_path']?.toString() ?? '',
      duration: json['duration']?.toString() ?? '',
      durationSecs: json['duration_secs']?.toString() ?? '',
      video: json['video']?.toString() ?? '',
      audio: json['audio']?.toString() ?? '',
      rating: json['rating']?.toString() ?? '0',
    );
  }

  double get ratingValue {
    try {
      return double.parse(rating);
    } catch (e) {
      return 0.0;
    }
  }
}

class MovieData {
  final String streamId;
  final String name;
  final String added;
  final String categoryId;
  final String containerExtension;
  final String customSid;
  final String directSource;

  MovieData({
    required this.streamId,
    required this.name,
    required this.added,
    required this.categoryId,
    required this.containerExtension,
    required this.customSid,
    required this.directSource,
  });

  factory MovieData.fromJson(Map<String, dynamic> json) {
    return MovieData(
      streamId: json['stream_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      added: json['added']?.toString() ?? '',
      categoryId: json['category_id']?.toString() ?? '',
      containerExtension: json['container_extension']?.toString() ?? 'mp4',
      customSid: json['custom_sid']?.toString() ?? '',
      directSource: json['direct_source']?.toString() ?? '',
    );
  }
}

