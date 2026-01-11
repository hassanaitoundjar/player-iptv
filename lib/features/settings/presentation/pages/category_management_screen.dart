import '../../../../core/exports/app_exports.dart';

class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late TabController _tabController;

  List<CategoryModel> _liveCategories = [];
  List<CategoryModel> _vodCategories = [];
  List<CategoryModel> _seriesCategories = [];

  bool _isLoading = true;
  String _selectedTab = 'live';

  // Remote control navigation
  final FocusNode _keyboardFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  int _focusedIndex = 0;
  bool _isBackButtonFocused = false;
  bool _isFirstTimeSetup = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() {
          _selectedTab = _tabController.index == 0
              ? 'live'
              : _tabController.index == 1
                  ? 'vod'
                  : 'series';
          _focusedIndex = 0;
        });
      }
    });

    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null && args['isFirstTimeSetup'] == true) {
      _isFirstTimeSetup = true;
    }

    _loadCategories();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _keyboardFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        _apiService.getLiveCategories(),
        _apiService.getVodCategories(),
        _apiService.getSeriesCategories(),
      ]);

      setState(() {
        _liveCategories = results[0];
        _vodCategories = results[1];
        _seriesCategories = results[2];
        _isLoading = false;
      });

      // Save to cache
      await Future.wait([
        StorageHelper.saveLiveCategories(
            _liveCategories.map((e) => e.toJson()).toList()),
        StorageHelper.saveVodCategories(
            _vodCategories.map((e) => e.toJson()).toList()),
        StorageHelper.saveSeriesCategories(
            _seriesCategories.map((e) => e.toJson()).toList()),
      ]);
    } catch (e) {
      // Try to load from cache
      final cachedLive = StorageHelper.getCachedLiveCategories();
      final cachedVod = StorageHelper.getCachedVodCategories();
      final cachedSeries = StorageHelper.getCachedSeriesCategories();

      setState(() {
        if (cachedLive != null) {
          _liveCategories =
              cachedLive.map((e) => CategoryModel.fromJson(e)).toList();
        }
        if (cachedVod != null) {
          _vodCategories =
              cachedVod.map((e) => CategoryModel.fromJson(e)).toList();
        }
        if (cachedSeries != null) {
          _seriesCategories =
              cachedSeries.map((e) => CategoryModel.fromJson(e)).toList();
        }
        _isLoading = false;
      });
    }
  }

  List<CategoryModel> get _currentCategories {
    switch (_selectedTab) {
      case 'live':
        return _liveCategories;
      case 'vod':
        return _vodCategories;
      case 'series':
        return _seriesCategories;
      default:
        return [];
    }
  }

  bool _isCategoryHidden(String categoryId) {
    return StorageHelper.isCategoryHidden(categoryId, _selectedTab);
  }

  Future<void> _toggleCategory(String categoryId, bool hide) async {
    await StorageHelper.toggleCategoryVisibility(
        categoryId, _selectedTab, hide);
    setState(() {});
  }

  Future<void> _completeSetup() async {
    await StorageHelper.setFirstTimeSetupDone(true);
    Get.offAllNamed('/home');
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = MediaQuery.of(context).size.shortestSide < 600;

    return RawKeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKey: (event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            if (_focusedIndex < _currentCategories.length - 1) {
              setState(() => _focusedIndex++);
            }
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            if (_focusedIndex > 0) {
              setState(() => _focusedIndex--);
            }
          } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            if (_isBackButtonFocused) {
              Get.back();
            } else {
              setState(() => _isBackButtonFocused = true);
            }
          } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            setState(() => _isBackButtonFocused = false);
          }
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        floatingActionButton: _isFirstTimeSetup
            ? FloatingActionButton.extended(
                onPressed: _completeSetup,
                backgroundColor: AppTheme.primaryGreen,
                icon: const Icon(FontAwesomeIcons.check),
                label: const Text('Continue'),
              )
            : null,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.backgroundDark,
                AppTheme.surfaceDark,
                AppTheme.backgroundDark,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // App Bar
                _buildAppBar(isPhone: isPhone),

                // Tabs
                _buildTabs(isPhone: isPhone),

                // Content
                Expanded(
                  child: _isLoading
                      ? Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.primaryGreen,
                          ),
                        )
                      : _currentCategories.isEmpty
                          ? Center(
                              child: Text(
                                'No categories available',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: isPhone ? 14 : 16,
                                ),
                              ),
                            )
                          : _buildCategoryList(isPhone: isPhone),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar({bool isPhone = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isPhone ? 12 : 20,
        vertical: isPhone ? 10 : 16,
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: _isBackButtonFocused
                  ? AppTheme.primaryGreen.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(isPhone ? 8 : 10),
              border: Border.all(
                color: _isBackButtonFocused
                    ? AppTheme.primaryGreen
                    : Colors.white.withValues(alpha: 0.2),
                width: _isBackButtonFocused ? 2.0 : 1.0,
              ),
            ),
            child: IconButton(
              icon: Icon(
                _isFirstTimeSetup
                    ? FontAwesomeIcons.rightFromBracket
                    : FontAwesomeIcons.arrowLeft,
                color:
                    _isBackButtonFocused ? AppTheme.primaryGreen : Colors.white,
                size: isPhone ? 18 : 22,
              ),
              onPressed: () {
                if (_isFirstTimeSetup) {
                  // If backing out of setup, maybe logout? Or just go home (less safe)
                  // Better to complete it. But let's allow logout.
                  Get.back(); // Or custom logout logic
                } else {
                  Get.back();
                }
              },
              padding: EdgeInsets.all(isPhone ? 8 : 12),
            ),
          ),
          SizedBox(width: isPhone ? 12 : 16),
          Expanded(
            child: Text(
              _isFirstTimeSetup
                  ? 'Personalize Your Content'
                  : 'Category Management',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: isPhone ? 20 : 26,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs({bool isPhone = false}) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: isPhone ? 12 : 20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(isPhone ? 8 : 12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppTheme.primaryGreen,
          borderRadius: BorderRadius.circular(isPhone ? 8 : 12),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withValues(alpha: 0.6),
        labelStyle: TextStyle(
          fontSize: isPhone ? 12 : 14,
          fontWeight: FontWeight.bold,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: isPhone ? 12 : 14,
          fontWeight: FontWeight.normal,
        ),
        tabs: const [
          Tab(text: 'Live TV'),
          Tab(text: 'Movies'),
          Tab(text: 'Series'),
        ],
      ),
    );
  }

  Widget _buildCategoryList({bool isPhone = false}) {
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.all(isPhone ? 12 : 20),
      itemCount: _currentCategories.length,
      itemBuilder: (context, index) {
        final category = _currentCategories[index];
        final isHidden = _isCategoryHidden(category.categoryId);
        final isFocused = !_isBackButtonFocused && _focusedIndex == index;

        return Padding(
          padding: EdgeInsets.only(bottom: isPhone ? 8 : 12),
          child: _buildCategoryCard(
            category: category,
            isHidden: isHidden,
            isFocused: isFocused,
            isPhone: isPhone,
          ),
        );
      },
    );
  }

  Widget _buildCategoryCard({
    required CategoryModel category,
    required bool isHidden,
    required bool isFocused,
    required bool isPhone,
  }) {
    return InkWell(
      onTap: () => _toggleCategory(category.categoryId, !isHidden),
      borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(isPhone ? 12 : 16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
          border: Border.all(
            color: isFocused
                ? AppTheme.primaryGreen
                : Colors.white.withValues(alpha: 0.1),
            width: isFocused ? 2.0 : 1.0,
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            // Category Icon
            Container(
              padding: EdgeInsets.all(isPhone ? 8 : 10),
              decoration: BoxDecoration(
                color: isHidden
                    ? Colors.red.withValues(alpha: 0.2)
                    : AppTheme.primaryGreen.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                isHidden ? FontAwesomeIcons.eyeSlash : FontAwesomeIcons.eye,
                color: isHidden ? Colors.red : AppTheme.primaryGreen,
                size: isPhone ? 16 : 20,
              ),
            ),
            SizedBox(width: isPhone ? 12 : 16),

            // Category Name
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.categoryName,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isPhone ? 14 : 16,
                      fontWeight: FontWeight.w500,
                      decoration: isHidden ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    isHidden ? 'Hidden' : 'Visible',
                    style: TextStyle(
                      color: isHidden
                          ? Colors.red.withValues(alpha: 0.7)
                          : AppTheme.primaryGreen.withValues(alpha: 0.7),
                      fontSize: isPhone ? 11 : 12,
                    ),
                  ),
                ],
              ),
            ),

            // Toggle Switch
            Switch(
              value: !isHidden,
              onChanged: (value) =>
                  _toggleCategory(category.categoryId, !value),
              activeColor: AppTheme.primaryGreen,
            ),
          ],
        ),
      ),
    );
  }
}
