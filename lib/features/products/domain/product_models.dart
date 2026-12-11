import '../../auth/domain/auth_models.dart';

class ProductCategory {
  final int? id;
  final String name;
  final String? description;
  final String createdAt;

  const ProductCategory({
    this.id,
    required this.name,
    this.description,
    required this.createdAt,
  });

  factory ProductCategory.fromMap(Map<String, dynamic> map) => ProductCategory(
    id: map['id'] as int?,
    name: map['name'] as String,
    description: map['description'] as String?,
    createdAt: map['created_at'] as String,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'description': description,
    'created_at': createdAt,
  };
}

class ProductSizePrice {
  final int? id;
  final int productId;
  final String size;
  final int price;

  const ProductSizePrice({
    this.id,
    required this.productId,
    required this.size,
    required this.price,
  });

  factory ProductSizePrice.fromMap(Map<String, dynamic> map) =>
      ProductSizePrice(
        id: map['id'] as int?,
        productId: map['product_id'] as int,
        size: map['size'] as String,
        price: map['price'] as int,
      );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'product_id': productId,
    'size': size,
    'price': price,
  };
}

class ProductExtra {
  final int id;
  final String name;
  final int price;
  final bool isAvailable;

  const ProductExtra({
    required this.id,
    required this.name,
    required this.price,
    this.isAvailable = true,
  });

  factory ProductExtra.fromMap(Map<String, dynamic> map) => ProductExtra(
    id: map['id'] as int,
    name: map['name'] as String,
    price: map['price'] as int,
    isAvailable: (map['is_available'] as int? ?? 1) == 1,
  );
}

class Product {
  final int? id;
  final int categoryId;
  final String name;
  final String? description;
  final String? imagePath;
  final bool isAvailable;
  final String? ingredientsText;
  final String createdAt;
  final String updatedAt;
  final String? categoryName;
  final List<ProductSizePrice> sizes;
  final List<ProductExtra> extras;

  const Product({
    this.id,
    required this.categoryId,
    required this.name,
    this.description,
    this.imagePath,
    this.isAvailable = true,
    this.ingredientsText,
    required this.createdAt,
    required this.updatedAt,
    this.categoryName,
    this.sizes = const [],
    this.extras = const [],
  });

  int get minPrice {
    if (sizes.isEmpty) return 0;
    return sizes.map((s) => s.price).reduce((a, b) => a < b ? a : b);
  }

  Product copyWith({
    int? id,
    int? categoryId,
    String? name,
    String? description,
    String? imagePath,
    bool? isAvailable,
    String? ingredientsText,
    String? createdAt,
    String? updatedAt,
    String? categoryName,
    List<ProductSizePrice>? sizes,
    List<ProductExtra>? extras,
  }) {
    return Product(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      description: description ?? this.description,
      imagePath: imagePath ?? this.imagePath,
      isAvailable: isAvailable ?? this.isAvailable,
      ingredientsText: ingredientsText ?? this.ingredientsText,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      categoryName: categoryName ?? this.categoryName,
      sizes: sizes ?? this.sizes,
      extras: extras ?? this.extras,
    );
  }

  factory Product.fromMap(
    Map<String, dynamic> map, {
    List<ProductSizePrice>? sizes,
    List<ProductExtra>? extras,
  }) {
    return Product(
      id: map['id'] as int?,
      categoryId: map['category_id'] as int,
      name: map['name'] as String,
      description: map['description'] as String?,
      imagePath: map['image_path'] as String?,
      isAvailable: (map['is_available'] as int? ?? 1) == 1,
      ingredientsText: map['ingredients_text'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
      categoryName: map['category_name'] as String?,
      sizes: sizes ?? const [],
      extras: extras ?? const [],
    );
  }

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'restaurant_id': TenantContext.restaurantId,
    'category_id': categoryId,
    'name': name,
    'description': description,
    'image_path': imagePath,
    'is_available': isAvailable ? 1 : 0,
    'ingredients_text': ingredientsText,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}
