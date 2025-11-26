import 'package:flutter/material.dart';
import '../../../../core/exports/app_exports.dart';

class ContentDetailOverlay extends StatelessWidget {
  final dynamic content; // VodModel or SeriesModel
  final String type; // 'movie' or 'series'
  final VodInfoModel? movieInfo;
  final SeriesInfoModel? seriesInfo;
  final bool isFavorite;
  final VoidCallback onWatchNow;
  final VoidCallback onToggleFavorite;
  final VoidCallback? onMoreInfo;
  final int focusedButtonIndex; // 0 = Watch Now, 1 = Favorite, 2 = More Info

  const ContentDetailOverlay({
    super.key,
    required this.content,
    required this.type,
    this.movieInfo,
    this.seriesInfo,
    required this.isFavorite,
    required this.onWatchNow,
    required this.onToggleFavorite,
    this.onMoreInfo,
    this.focusedButtonIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isPhone = ResponsiveHelper.isPhone(context);
    final screenWidth = ResponsiveHelper.getWidth(context);
    final screenHeight = ResponsiveHelper.getHeight(context);
    
    // Get content details
    final title = type == 'movie' 
        ? (content as VodModel).name 
        : (content as SeriesModel).name;
    final cover = type == 'movie'
        ? (content as VodModel).streamIcon
        : (content as SeriesModel).cover;
    final plot = type == 'movie'
        ? (movieInfo?.info?.plot ?? '')
        : (seriesInfo?.info?.plot ?? '');
    
    // Get metadata
    final year = type == 'movie'
        ? (movieInfo?.info?.releasedate?.split('-').first ?? '')
        : (seriesInfo?.info?.releaseDate?.split('-').first ?? '');
    final rating = type == 'movie'
        ? (movieInfo?.info?.rating ?? '0')
        : (seriesInfo?.info?.rating ?? '0');
    final duration = type == 'movie'
        ? (movieInfo?.info?.duration ?? '')
        : (seriesInfo?.info?.episodeRunTime ?? '');
    final genre = type == 'movie'
        ? (movieInfo?.info?.genre ?? '')
        : (seriesInfo?.info?.genre ?? '');
    
    // Calculate overlay dimensions
    final overlayHeight = ResponsiveHelper.getValue(
      context: context,
      phone: screenHeight * 0.6,
      tablet: screenHeight * 0.65,
      laptop: screenHeight * 0.7,
      tv: screenHeight * 0.75,
    );
    final overlayWidth = ResponsiveHelper.getValue(
      context: context,
      phone: screenWidth * 0.9,
      tablet: screenWidth * 0.85,
      laptop: screenWidth * 0.8,
      tv: screenWidth * 0.75,
    );

    return Positioned(
      left: (screenWidth - overlayWidth) / 2,
      top: ResponsiveHelper.getValue(
        context: context,
        phone: screenHeight * 0.15,
        tablet: screenHeight * 0.1,
        laptop: screenHeight * 0.08,
        tv: screenHeight * 0.05,
      ),
      child: Container(
        width: overlayWidth,
        height: overlayHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.8),
              blurRadius: 30,
              spreadRadius: 5,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
          child: Stack(
            children: [
              // Background Image
              if (cover.isNotEmpty)
                Positioned.fill(
                  child: CachedNetworkImage(
                    imageUrl: cover,
                    fit: BoxFit.cover,
                    errorWidget: (context, url, error) => Container(
                      color: AppTheme.surfaceDark,
                      child: Center(
                        child: Icon(
                          type == 'movie' 
                              ? FontAwesomeIcons.film
                              : FontAwesomeIcons.tv,
                          color: Colors.white.withValues(alpha: 0.3),
                          size: 60,
                        ),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  color: AppTheme.surfaceDark,
                  child: Center(
                    child: Icon(
                      type == 'movie' 
                          ? FontAwesomeIcons.film
                          : FontAwesomeIcons.tv,
                      color: Colors.white.withValues(alpha: 0.3),
                      size: 60,
                    ),
                  ),
                ),
              
              // Gradient Overlay
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.3),
                        Colors.black.withValues(alpha: 0.7),
                        Colors.black.withValues(alpha: 0.95),
                      ],
                      stops: const [0.0, 0.4, 0.7, 1.0],
                    ),
                  ),
                ),
              ),
              
              // Content
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.all(
                    ResponsiveHelper.getValue(
                      context: context,
                      phone: 16.0,
                      tablet: 24.0,
                      laptop: 32.0,
                      tv: 40.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Title
                      Text(
                        title.toUpperCase(),
                        style: TextStyle(
                          fontSize: ResponsiveHelper.getFontSize(
                            context,
                            phone: 24.0,
                            tablet: 32.0,
                            laptop: 40.0,
                            tv: 48.0,
                          ),
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: Colors.black.withValues(alpha: 0.8),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      
                      SizedBox(height: ResponsiveHelper.getSpacing(context, phone: 12.0, tablet: 16.0, laptop: 20.0, tv: 24.0)),
                      
                      // Action Buttons
                      Row(
                        children: [
                          // Watch Now Button
                          Focus(
                            child: Builder(
                              builder: (context) {
                                final hasFocus = focusedButtonIndex == 0;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  transform: Matrix4.identity()..scale(
                                    RemoteControlHelper.getFocusScale(hasFocus, scale: 1.05),
                                  ),
                                  child: ElevatedButton.icon(
                                    onPressed: onWatchNow,
                                    icon: Icon(
                                      FontAwesomeIcons.play,
                                      size: ResponsiveHelper.getIconSize(context, phone: 14.0, tablet: 16.0, laptop: 18.0, tv: 20.0),
                                    ),
                                    label: Text(
                                      'Watch Now',
                                      style: TextStyle(
                                        fontSize: ResponsiveHelper.getFontSize(context, phone: 14.0, tablet: 16.0, laptop: 18.0, tv: 20.0),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: Colors.black,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: ResponsiveHelper.getHorizontalPadding(context) * 1.5,
                                        vertical: ResponsiveHelper.getVerticalPadding(context) * 0.8,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          
                          SizedBox(width: ResponsiveHelper.getSpacing(context, phone: 12.0, tablet: 16.0, laptop: 20.0, tv: 24.0)),
                          
                          // Favorite Button
                          Focus(
                            child: Builder(
                              builder: (context) {
                                final hasFocus = focusedButtonIndex == 1;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  transform: Matrix4.identity()..scale(
                                    RemoteControlHelper.getFocusScale(hasFocus, scale: 1.1),
                                  ),
                                  child: Container(
                                    width: ResponsiveHelper.getValue(
                                      context: context,
                                      phone: 44.0,
                                      tablet: 52.0,
                                      laptop: 60.0,
                                      tv: 68.0,
                                    ),
                                    height: ResponsiveHelper.getValue(
                                      context: context,
                                      phone: 44.0,
                                      tablet: 52.0,
                                      laptop: 60.0,
                                      tv: 68.0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.6),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: hasFocus 
                                            ? AppTheme.primaryGreen 
                                            : Colors.white.withValues(alpha: 0.3),
                                        width: RemoteControlHelper.getFocusBorderWidth(hasFocus, width: 2.0),
                                      ),
                                      boxShadow: RemoteControlHelper.getFocusShadow(hasFocus, AppTheme.primaryGreen),
                                    ),
                                    child: IconButton(
                                      onPressed: onToggleFavorite,
                                      icon: Icon(
                                        isFavorite 
                                            ? FontAwesomeIcons.solidHeart
                                            : FontAwesomeIcons.heart,
                                        color: isFavorite 
                                            ? AppTheme.primaryGreen
                                            : Colors.white,
                                        size: ResponsiveHelper.getIconSize(context, phone: 18.0, tablet: 20.0, laptop: 22.0, tv: 24.0),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      
                      SizedBox(height: ResponsiveHelper.getSpacing(context, phone: 16.0, tablet: 20.0, laptop: 24.0, tv: 28.0)),
                      
                      // Metadata
                      Wrap(
                        spacing: ResponsiveHelper.getSpacing(context, phone: 8.0, tablet: 12.0, laptop: 16.0, tv: 20.0),
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (year.isNotEmpty)
                            Text(
                              year,
                              style: TextStyle(
                                fontSize: ResponsiveHelper.getFontSize(context, phone: 12.0, tablet: 14.0, laptop: 16.0, tv: 18.0),
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          if (year.isNotEmpty && rating.isNotEmpty && rating != '0')
                            Text('•', style: TextStyle(color: Colors.white.withValues(alpha: 0.5))),
                          if (rating.isNotEmpty && rating != '0')
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  FontAwesomeIcons.star,
                                  size: ResponsiveHelper.getIconSize(context, phone: 12.0, tablet: 14.0, laptop: 16.0, tv: 18.0),
                                  color: AppTheme.primaryGreen,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  rating,
                                  style: TextStyle(
                                    fontSize: ResponsiveHelper.getFontSize(context, phone: 12.0, tablet: 14.0, laptop: 16.0, tv: 18.0),
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              ],
                            ),
                          if (duration.isNotEmpty)
                            Text(
                              duration,
                              style: TextStyle(
                                fontSize: ResponsiveHelper.getFontSize(context, phone: 12.0, tablet: 14.0, laptop: 16.0, tv: 18.0),
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          if (genre.isNotEmpty)
                            Text(
                              genre,
                              style: TextStyle(
                                fontSize: ResponsiveHelper.getFontSize(context, phone: 12.0, tablet: 14.0, laptop: 16.0, tv: 18.0),
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                        ],
                      ),
                      
                      SizedBox(height: ResponsiveHelper.getSpacing(context, phone: 12.0, tablet: 16.0, laptop: 20.0, tv: 24.0)),
                      
                      // Synopsis
                      if (plot.isNotEmpty)
                        Text(
                          plot,
                          style: TextStyle(
                            fontSize: ResponsiveHelper.getFontSize(context, phone: 13.0, tablet: 15.0, laptop: 17.0, tv: 19.0),
                            color: Colors.white.withValues(alpha: 0.85),
                            height: 1.4,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

