import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../theme/app_theme.dart';

class CategoryItem {
  final String id;
  final String name;

  CategoryItem({required this.id, required this.name});
}

class AppCategoryFilter extends StatelessWidget {
  final List<CategoryItem> categories;
  final String? selectedCategoryId;
  final bool showFavoritesOnly;
  final int favoriteCount;
  final Function(String?)? onCategorySelected;
  final Function()? onFavoritesSelected;
  final Function()? onAllSelected;

  const AppCategoryFilter({
    super.key,
    required this.categories,
    this.selectedCategoryId,
    this.showFavoritesOnly = false,
    this.favoriteCount = 0,
    this.onCategorySelected,
    this.onFavoritesSelected,
    this.onAllSelected,
  });

  @override
  Widget build(BuildContext context) {

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 30),
        children: [
          _buildCategoryChip(
            label: 'All',
            isSelected: !showFavoritesOnly && selectedCategoryId == null,
            onTap: onAllSelected ?? () {},
          ),
          const SizedBox(width: 12),
          _buildFavoritesChip(
            isSelected: showFavoritesOnly,
            count: favoriteCount,
            onTap: onFavoritesSelected ?? () {},
          ),
          const SizedBox(width: 12),
          ...categories.map((category) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _buildCategoryChip(
                  label: category.name,
                  isSelected: !showFavoritesOnly && selectedCategoryId == category.id,
                  onTap: () => onCategorySelected?.call(category.id),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildCategoryChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryGreen
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryGreen
                : Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.7),
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildFavoritesChip({
    required bool isSelected,
    required int count,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.favoriteRed
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppTheme.favoriteRed
                : Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? FontAwesomeIcons.solidHeart : FontAwesomeIcons.heart,
              color: isSelected ? Colors.white : const Color(0xFFFF6B6B),
              size: 14,
            ),
            const SizedBox(width: 8),
            Text(
              'Favorites',
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.7),
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.2)
                      : AppTheme.favoriteRed.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: isSelected ? Colors.white : AppTheme.favoriteRed,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

