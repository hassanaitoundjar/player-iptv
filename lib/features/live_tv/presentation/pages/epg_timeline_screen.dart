import 'dart:async';
import '../../../../core/exports/app_exports.dart';
import '../../../../data/models/live_channel_model.dart';
import '../../../../data/models/epg_model.dart';

class EpgTimelineScreen extends StatefulWidget {
  final LiveChannelModel? selectedChannel;
  final List<LiveChannelModel> channels;

  const EpgTimelineScreen({
    super.key,
    this.selectedChannel,
    required this.channels,
  });

  @override
  State<EpgTimelineScreen> createState() => _EpgTimelineScreenState();
}

class _EpgTimelineScreenState extends State<EpgTimelineScreen> {
  final ApiService _apiService = ApiService();
  final ScrollController _horizontalScrollController = ScrollController();
  final ScrollController _verticalScrollController = ScrollController();
  
  Map<String, List<EpgModel>> _epgData = {};
  List<LiveChannelModel> _channelsWithEpg = []; // Only channels that have EPG data
  bool _isLoading = true;
  DateTime _currentTime = DateTime.now();
  DateTime _startTime = DateTime.now();
  DateTime _endTime = DateTime.now().add(const Duration(days: 1));
  
  // Time slots (every 30 minutes)
  List<DateTime> _timeSlots = [];
  
  // Remote control navigation
  int _focusedChannelIndex = 0;
  int _focusedTimeSlotIndex = 0;
  final FocusNode _keyboardFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _initializeTimeSlots();
    _loadEpgData();
    
    // Auto-scroll to current time
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentTime();
    });
  }

  void _initializeTimeSlots() {
    // Start from current time (rounded down to nearest 30 minutes)
    final now = DateTime.now();
    final minutes = now.minute;
    final roundedMinutes = (minutes ~/ 30) * 30;
    _startTime = DateTime(now.year, now.month, now.day, now.hour, roundedMinutes);
    
    // Show next 24 hours from current time
    _endTime = _startTime.add(const Duration(days: 1));
    
    _timeSlots = [];
    var current = _startTime;
    while (current.isBefore(_endTime)) {
      _timeSlots.add(current);
      current = current.add(const Duration(minutes: 30));
    }
    
    _currentTime = DateTime.now();
  }

  Future<void> _loadEpgData() async {
    setState(() => _isLoading = true);
    
    try {
      // Get EPG for all channels that have epgChannelId (limit to first 50 for performance)
      final channelsWithEpgId = widget.channels
          .where((ch) => ch.epgChannelId.isNotEmpty)
          .take(50)
          .toList();
      
      if (channelsWithEpgId.isEmpty) {
        setState(() {
          _epgData = {};
          _channelsWithEpg = [];
          _isLoading = false;
        });
        return;
      }
      
      final channelIds = channelsWithEpgId
          .map((ch) => ch.streamId)
          .toList();
      
      final epgData = await _apiService.getEpgForChannels(channelIds);
      
      // Filter out channels that don't have any EPG data
      final channelsWithEpgData = channelsWithEpgId.where((channel) {
        final epgList = epgData[channel.streamId] ?? [];
        return epgList.isNotEmpty;
      }).toList();
      
      // Update EPG data to only include channels with actual EPG data
      final filteredEpgData = <String, List<EpgModel>>{};
      for (final channel in channelsWithEpgData) {
        if (epgData.containsKey(channel.streamId)) {
          filteredEpgData[channel.streamId] = epgData[channel.streamId]!;
        }
      }
      
      setState(() {
        _epgData = filteredEpgData;
        _channelsWithEpg = channelsWithEpgData;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      setState(() {
        _epgData = {};
        _channelsWithEpg = [];
        _isLoading = false;
      });
    }
  }

  void _scrollToCurrentTime() {
    if (!_horizontalScrollController.hasClients) return;
    
    // Scroll to the first time slot (which is current time)
    // Since we start from current time, just scroll to the beginning
    _horizontalScrollController.animateTo(
      0.0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
    );
  }


  List<EpgModel> _getEpgForChannel(String streamId) {
    return _epgData[streamId] ?? [];
  }

  EpgModel? _getCurrentProgram(String streamId) {
    final epgList = _getEpgForChannel(streamId);
      return epgList.firstWhere(
      (epg) => epg.isLive,
      orElse: () => epgList.isNotEmpty ? epgList.first : EpgModel(
        id: '',
        epgId: '',
        title: 'No EPG data',
        lang: 'en',
        start: '',
        end: '',
        description: '',
        channelId: streamId,
        startTimestamp: (DateTime.now().millisecondsSinceEpoch ~/ 1000).toString(),
        stopTimestamp: (DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000).toString(),
      ),
    );
  }

  List<EpgModel> _getProgramsForTimeSlot(String streamId, DateTime timeSlot) {
    final epgList = _getEpgForChannel(streamId);
    final slotEnd = timeSlot.add(const Duration(minutes: 30));
    final now = DateTime.now();
    
    return epgList.where((epg) {
      try {
        final start = DateTime.fromMillisecondsSinceEpoch(int.parse(epg.startTimestamp) * 1000);
        final end = DateTime.fromMillisecondsSinceEpoch(int.parse(epg.stopTimestamp) * 1000);
        // Only show programs that are current or future (not completely in the past)
        // Program must overlap with time slot AND not be completely in the past
        return (start.isBefore(slotEnd) && end.isAfter(timeSlot)) && end.isAfter(now);
      } catch (e) {
        return false;
      }
    }).toList();
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    _verticalScrollController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  bool _isPhone(BuildContext context) {
    return ResponsiveHelper.isPhone(context);
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = _isPhone(context);
    
    return RawKeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKey: _handleRemoteNavigation,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(FontAwesomeIcons.arrowLeft, color: Colors.white),
            onPressed: () => Get.back(),
          ),
          title: Text(
            'EPG Timeline',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        body: _isLoading
            ? Center(
                child: CircularProgressIndicator(color: AppTheme.primaryGreen),
              )
            : Column(
                children: [
                  // Time header (horizontal scrollable)
                  _buildTimeHeader(isPhone: isPhone),
                  
                  // EPG Grid (channels x time slots)
                  Expanded(
                    child: _buildEpgGrid(isPhone: isPhone),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildTimeHeader({bool isPhone = false}) {
    return Container(
      height: isPhone ? 50 : 60,
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      child: ListView.builder(
        controller: _horizontalScrollController,
        scrollDirection: Axis.horizontal,
        itemCount: _timeSlots.length,
        itemBuilder: (context, index) {
          final timeSlot = _timeSlots[index];
          final isCurrentHour = timeSlot.hour == _currentTime.hour &&
              timeSlot.day == _currentTime.day;
          final isHalfHour = timeSlot.minute == 30;
          
          return Container(
            width: 120,
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              color: isCurrentHour ? AppTheme.primaryGreen.withValues(alpha: 0.1) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${timeSlot.hour.toString().padLeft(2, '0')}:${timeSlot.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: isCurrentHour ? AppTheme.primaryGreen : Colors.white,
                    fontSize: isPhone ? 11 : 12,
                    fontWeight: isCurrentHour ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                if (isHalfHour)
                  Container(
                    margin: EdgeInsets.only(top: 4),
                    width: 1,
                    height: 8,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEpgGrid({bool isPhone = false}) {
    // Use only channels that have EPG data
    final filteredChannels = _channelsWithEpg;
    
    if (filteredChannels.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              FontAwesomeIcons.calendarXmark,
              size: 64,
              color: Colors.white.withValues(alpha: 0.5),
            ),
            SizedBox(height: 16),
            Text(
              'No EPG Data Available',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'No channels with EPG information found',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }
    
    return Row(
      children: [
        // Channel list (fixed left column)
        Container(
          width: isPhone ? 120 : 180,
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark,
            border: Border(
              right: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
          ),
          child: ListView.builder(
            controller: _verticalScrollController,
            itemCount: filteredChannels.length,
            itemBuilder: (context, index) {
              final channel = filteredChannels[index];
              final isFocused = _focusedChannelIndex == index;
              
              return GestureDetector(
                onTap: () {
                  setState(() => _focusedChannelIndex = index);
                },
                child: Container(
                  height: isPhone ? 80 : 100,
                  padding: EdgeInsets.all(isPhone ? 8 : 12),
                  decoration: BoxDecoration(
                    color: isFocused 
                        ? AppTheme.primaryGreen.withValues(alpha: 0.2)
                        : Colors.transparent,
                    border: Border(
                      bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (channel.streamIcon.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: CachedNetworkImage(
                            imageUrl: channel.streamIcon,
                            width: isPhone ? 40 : 50,
                            height: isPhone ? 30 : 40,
                            fit: BoxFit.contain,
                            errorWidget: (context, url, error) => Icon(
                              FontAwesomeIcons.tv,
                              size: isPhone ? 20 : 24,
                              color: Colors.white.withValues(alpha: 0.5),
                            ),
                          ),
                        )
                      else
                        Icon(
                          FontAwesomeIcons.tv,
                          size: isPhone ? 20 : 24,
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                      SizedBox(height: 4),
                      Text(
                        channel.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isFocused ? AppTheme.primaryGreen : Colors.white,
                          fontSize: isPhone ? 9 : 10,
                          fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        
        // EPG Programs (scrollable)
        Expanded(
          child: SingleChildScrollView(
            controller: _horizontalScrollController,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: _timeSlots.length * 120.0,
              child: ListView.builder(
                itemCount: filteredChannels.length,
                itemBuilder: (context, channelIndex) {
                  final channel = filteredChannels[channelIndex];
                  
                  return Container(
                    height: isPhone ? 80 : 100,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                    ),
                    child: Row(
                      children: _timeSlots.map((timeSlot) {
                        final programs = _getProgramsForTimeSlot(channel.streamId, timeSlot);
                        final program = programs.isNotEmpty ? programs.first : null;
                        
                        return _buildProgramCell(
                          program: program,
                          timeSlot: timeSlot,
                          isPhone: isPhone,
                          channel: channel,
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgramCell({
    EpgModel? program,
    required DateTime timeSlot,
    required bool isPhone,
    required LiveChannelModel channel,
  }) {
    if (program == null) {
      return Container(
        width: 120,
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
          ),
        ),
      );
    }
    
    final isLive = program.isLive;
    final progress = program.progress;
    
    try {
      final start = DateTime.fromMillisecondsSinceEpoch(int.parse(program.startTimestamp) * 1000);
      final end = DateTime.fromMillisecondsSinceEpoch(int.parse(program.stopTimestamp) * 1000);
      final duration = end.difference(start);
      final width = (duration.inMinutes / 30.0) * 120.0; // 120px per 30 minutes
      
      return GestureDetector(
        onTap: () => _showProgramDetails(program, channel),
        child: Container(
          width: width,
          margin: EdgeInsets.symmetric(horizontal: 1, vertical: 2),
          padding: EdgeInsets.all(isPhone ? 6 : 8),
          decoration: BoxDecoration(
            color: isLive 
                ? AppTheme.primaryGreen.withValues(alpha: 0.3)
                : AppTheme.surfaceDark.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: isLive ? AppTheme.primaryGreen : Colors.white.withValues(alpha: 0.2),
              width: isLive ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                program.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isPhone ? 10 : 11,
                  fontWeight: isLive ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              if (isLive && progress > 0)
                Container(
                  margin: EdgeInsets.only(top: 4),
                  height: 2,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen,
                    borderRadius: BorderRadius.circular(1),
                  ),
                  child: FractionallySizedBox(
                    widthFactor: progress,
                    alignment: Alignment.centerLeft,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    } catch (e) {
      return Container(width: 120);
    }
  }

  void _showProgramDetails(EpgModel program, LiveChannelModel channel) {
    final isPhone = _isPhone(context);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
        ),
        title: Text(program.title, style: TextStyle(color: Colors.white)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (program.description.isNotEmpty) ...[
                Text(
                  'Description',
                  style: TextStyle(
                    color: AppTheme.primaryGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: isPhone ? 14 : 16,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  program.description,
                  style: TextStyle(color: Colors.white70, fontSize: isPhone ? 13 : 14),
                ),
                SizedBox(height: 16),
              ],
              Row(
                children: [
                  Icon(FontAwesomeIcons.clock, size: 14, color: Colors.white70),
                  SizedBox(width: 8),
                  Text(
                    '${program.start} - ${program.end}',
                    style: TextStyle(color: Colors.white70, fontSize: isPhone ? 12 : 13),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close', style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
          ),
          if (channel.hasCatchup && program.isLive)
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _playCatchup(channel, program);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
              ),
              child: Text('Watch from Start', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  void _playCatchup(LiveChannelModel channel, EpgModel program) {
    try {
      final startTime = DateTime.fromMillisecondsSinceEpoch(
        int.parse(program.startTimestamp) * 1000,
      );
      
      // Build catch-up URL (format depends on provider)
      final catchupUrl = '${_apiService.buildLiveStreamUrl(channel.streamId)}?start=${startTime.toIso8601String()}';
      
      Get.toNamed('/player', arguments: {
        'type': 'live',
        'id': channel.streamId,
        'title': channel.name,
        'url': catchupUrl,
        'icon': channel.streamIcon,
        'hasCatchup': true,
      });
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to play catch-up: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }


  void _handleRemoteNavigation(RawKeyEvent event) {
    if (event is! RawKeyDownEvent) return;
    
    final key = event.logicalKey;
    final filteredChannels = _channelsWithEpg;
    
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _focusedChannelIndex = (_focusedChannelIndex - 1).clamp(0, filteredChannels.length - 1);
      });
      _scrollToChannel(_focusedChannelIndex);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _focusedChannelIndex = (_focusedChannelIndex + 1).clamp(0, filteredChannels.length - 1);
      });
      _scrollToChannel(_focusedChannelIndex);
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      setState(() {
        _focusedTimeSlotIndex = (_focusedTimeSlotIndex - 1).clamp(0, _timeSlots.length - 1);
      });
      _scrollToTimeSlot(_focusedTimeSlotIndex);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      setState(() {
        _focusedTimeSlotIndex = (_focusedTimeSlotIndex + 1).clamp(0, _timeSlots.length - 1);
      });
      _scrollToTimeSlot(_focusedTimeSlotIndex);
    } else if (key == LogicalKeyboardKey.select || key == LogicalKeyboardKey.enter) {
      if (_focusedChannelIndex < filteredChannels.length) {
        final channel = filteredChannels[_focusedChannelIndex];
        final program = _getCurrentProgram(channel.streamId);
        if (program != null) {
          _showProgramDetails(program, channel);
        }
      }
    } else if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack) {
      Get.back();
    }
  }

  void _scrollToChannel(int index) {
    if (!_verticalScrollController.hasClients) return;
    
    final channelHeight = _isPhone(context) ? 80.0 : 100.0;
    final scrollPosition = index * channelHeight;
    
    _verticalScrollController.animateTo(
      scrollPosition.clamp(0.0, _verticalScrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  void _scrollToTimeSlot(int index) {
    if (!_horizontalScrollController.hasClients) return;
    
    final slotWidth = 120.0;
    final screenWidth = MediaQuery.of(context).size.width;
    final scrollPosition = (index * slotWidth) - (screenWidth / 2) + (slotWidth / 2);
    
    _horizontalScrollController.animateTo(
      scrollPosition.clamp(0.0, _horizontalScrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }
}

