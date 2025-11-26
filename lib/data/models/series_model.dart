class SeriesModel {
  final String num;
  final String name;
  final String seriesId;
  final String cover;
  final String plot;
  final String cast;
  final String director;
  final String genre;
  final String releaseDate;
  final String lastModified;
  final String rating;
  final String rating5based;
  final String backdropPath;
  final String youtubeTrailer;
  final String episodeRunTime;
  final String categoryId;

  SeriesModel({
    required this.num,
    required this.name,
    required this.seriesId,
    required this.cover,
    required this.plot,
    required this.cast,
    required this.director,
    required this.genre,
    required this.releaseDate,
    required this.lastModified,
    required this.rating,
    required this.rating5based,
    required this.backdropPath,
    required this.youtubeTrailer,
    required this.episodeRunTime,
    required this.categoryId,
  });

  factory SeriesModel.fromJson(Map<String, dynamic> json) {
    return SeriesModel(
      num: json['num']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown Series',
      seriesId: json['series_id']?.toString() ?? '',
      cover: json['cover']?.toString() ?? '',
      plot: json['plot']?.toString() ?? '',
      cast: json['cast']?.toString() ?? '',
      director: json['director']?.toString() ?? '',
      genre: json['genre']?.toString() ?? '',
      releaseDate: json['releaseDate']?.toString() ?? '',
      lastModified: json['last_modified']?.toString() ?? '',
      rating: json['rating']?.toString() ?? '0',
      rating5based: json['rating_5based']?.toString() ?? '0',
      backdropPath: json['backdrop_path']?.toString() ?? '',
      youtubeTrailer: json['youtube_trailer']?.toString() ?? '',
      episodeRunTime: json['episode_run_time']?.toString() ?? '',
      categoryId: json['category_id']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'num': num,
      'name': name,
      'series_id': seriesId,
      'cover': cover,
      'plot': plot,
      'cast': cast,
      'director': director,
      'genre': genre,
      'releaseDate': releaseDate,
      'last_modified': lastModified,
      'rating': rating,
      'rating_5based': rating5based,
      'backdrop_path': backdropPath,
      'youtube_trailer': youtubeTrailer,
      'episode_run_time': episodeRunTime,
      'category_id': categoryId,
    };
  }

  double get ratingValue {
    try {
      return double.parse(rating5based) / 2;
    } catch (e) {
      return 0.0;
    }
  }
}

