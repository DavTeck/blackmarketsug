import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../models/category.dart';
import '../models/delivery_zone.dart';
import '../models/product.dart';
import '../services/api_client.dart';

class StoreProvider extends ChangeNotifier {
  final ApiClient apiClient;

  List<DeliveryZone> _zones = const [];
  List<Category> _categories = const [];
  List<Product> _products = const [];
  List<Product> _myListings = const [];

  DeliveryZone? _selectedZone;
  String? _selectedCategorySlug;
  String _searchQuery = '';
  String _sortBy = 'newest';
  bool _featuredOnly = false;

  bool _loading = false;
  bool _loadingMyListings = false;
  String? _error;

  StoreProvider({required this.apiClient});

  List<DeliveryZone> get zones => _zones;
  List<Category> get categories => _categories;
  List<Product> get products => _products;
  List<Product> get myListings => _myListings;

  DeliveryZone? get selectedZone => _selectedZone;
  String? get selectedCategorySlug => _selectedCategorySlug;
  String get searchQuery => _searchQuery;
  String get sortBy => _sortBy;
  bool get featuredOnly => _featuredOnly;

  bool get loading => _loading;
  bool get loadingMyListings => _loadingMyListings;
  String? get error => _error;

  Future<void> bootstrap() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        apiClient.get('/zones/'),
        apiClient.get('/categories/'),
        apiClient.get('/products/', queryParams: _buildProductQuery()),
      ]);

      _zones = _parseList(results[0], DeliveryZone.fromJson);
      _categories = _parseList(results[1], Category.fromJson);
      _products = _parseList(results[2], Product.fromJson);

      if (_selectedZone == null && _zones.isNotEmpty) {
        _selectedZone = _zones.first;
      } else if (_selectedZone != null && _zones.isNotEmpty) {
        _selectedZone = _zones.firstWhere(
          (z) => z.id == _selectedZone!.id,
          orElse: () => _zones.first,
        );
      }
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> fetchProducts() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await apiClient.get(
        '/products/',
        queryParams: _buildProductQuery(),
      );
      _products = _parseList(data, Product.fromJson);
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> selectZone(DeliveryZone zone) async {
    _selectedZone = zone;
    notifyListeners();
  }

  Future<void> selectCategory(String? slug) async {
    _selectedCategorySlug = slug;
    await fetchProducts();
  }

  Future<void> setSearchQuery(String query) async {
    _searchQuery = query.trim();
    await fetchProducts();
  }

  Future<void> setSortBy(String sort) async {
    _sortBy = sort;
    await fetchProducts();
  }

  Future<void> setFeaturedOnly(bool value) async {
    _featuredOnly = value;
    await fetchProducts();
  }

  Future<void> loadMyListings() async {
    if (apiClient.token == null) {
      _myListings = const [];
      notifyListeners();
      return;
    }
    _loadingMyListings = true;
    notifyListeners();

    try {
      final data = await apiClient.get(
        '/products/',
        queryParams: const {'mine': 'true', 'sort': 'newest'},
      );
      _myListings = _parseList(data, Product.fromJson);
    } catch (_) {
      // Errors are surfaced cleanly by actions or retry.
    } finally {
      _loadingMyListings = false;
      notifyListeners();
    }
  }

  Future<Product> createProduct({
    required String title,
    required String description,
    required double price,
    double? originalPrice,
    required int stock,
    required int categoryId,
    int? originZoneId,
    String imageUrl = '',
    String accentHex = '#F5A623',
    bool shipsNationwide = true,
  }) async {
    final payload = <String, dynamic>{
      'title': title.trim(),
      'description': description.trim(),
      'price': price.toStringAsFixed(2),
      'stock': stock,
      'category_id': categoryId,
      'ships_nationwide': shipsNationwide,
      'accent_hex': accentHex,
      if (originalPrice != null && originalPrice > price)
        'original_price': originalPrice.toStringAsFixed(2),
      'origin_zone_id': ?originZoneId,
      if (imageUrl.trim().isNotEmpty) 'image_url': imageUrl.trim(),
    };

    final data = await apiClient.post('/products/', body: payload);
    final created = Product.fromJson(data as Map<String, dynamic>);

    _myListings = [created, ..._myListings];
    _products = [created, ..._products];
    notifyListeners();
    return created;
  }

  Future<void> deleteProduct(int productId) async {
    await apiClient.delete('/products/$productId/');
    _myListings = _myListings.where((p) => p.id != productId).toList();
    _products = _products.where((p) => p.id != productId).toList();
    notifyListeners();
  }

  void clearMyListings() {
    _myListings = const [];
    notifyListeners();
  }

  Map<String, String> _buildProductQuery() {
    final params = <String, String>{
      'sort': _sortBy,
    };
    if (_selectedCategorySlug != null && _selectedCategorySlug!.isNotEmpty) {
      params['category'] = _selectedCategorySlug!;
    }
    if (_searchQuery.isNotEmpty) {
      params['search'] = _searchQuery;
    }
    if (_featuredOnly) {
      params['featured'] = 'true';
    }
    return params;
  }

  List<T> _parseList<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().map(fromJson).toList();
    }
    if (raw is Map && raw['results'] is List) {
      return (raw['results'] as List)
          .whereType<Map<String, dynamic>>()
          .map(fromJson)
          .toList();
    }
    return const [];
  }
}
