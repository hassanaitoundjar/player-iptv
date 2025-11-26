class CategoryModel {
  final String categoryId;
  final String categoryName;
  final String parentId;

  CategoryModel({
    required this.categoryId,
    required this.categoryName,
    required this.parentId,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      categoryId: json['category_id']?.toString() ?? '',
      categoryName: json['category_name']?.toString() ?? 'Unknown',
      parentId: json['parent_id']?.toString() ?? '0',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'category_id': categoryId,
      'category_name': categoryName,
      'parent_id': parentId,
    };
  }
}

