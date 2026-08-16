import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/catalogue_models.dart';

final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  final dio = ref.read(dioClientProvider).dio;
  final res  = await dio.get(ApiEndpoints.categories);
  final list = res.data['data'] as List;
  return list.map((e) => Category.fromJson(e as Map<String, dynamic>)).toList();
});

final selectedCategoryProvider = StateProvider<String?>((ref) => null);
final searchQueryProvider       = StateProvider<String>((ref) => '');

class CatalogueState {
  final List<Product> products;
  final bool          isLoading;
  final bool          isLoadingMore;
  final bool          hasMore;
  final int           currentPage;
  final String?       error;

  const CatalogueState({
    this.products      = const [],
    this.isLoading     = false,
    this.isLoadingMore = false,
    this.hasMore       = true,
    this.currentPage   = 0,
    this.error,
  });

  CatalogueState copyWith({
    List<Product>? products, bool? isLoading, bool? isLoadingMore,
    bool? hasMore, int? currentPage, String? error,
  }) => CatalogueState(
    products:      products      ?? this.products,
    isLoading:     isLoading     ?? this.isLoading,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    hasMore:       hasMore       ?? this.hasMore,
    currentPage:   currentPage   ?? this.currentPage,
    error:         error,
  );
}

final catalogueProvider =
StateNotifierProvider<CatalogueNotifier, CatalogueState>((ref) {
  return CatalogueNotifier(ref.read(dioClientProvider));
});

class CatalogueNotifier extends StateNotifier<CatalogueState> {
  final DioClient _client;
  CatalogueNotifier(this._client) : super(const CatalogueState()) { load(); }

  Future<void> load({String? keyword, String? categoryId, bool refresh = false}) async {
    if (state.isLoading || state.isLoadingMore) return;
    final page = refresh ? 0 : state.currentPage;
    state = state.copyWith(
      isLoading: refresh || page == 0, isLoadingMore: page > 0,
    );
    try {
      final params = <String, dynamic>{'page': page, 'size': 20};
      if (keyword != null && keyword.isNotEmpty) params['keyword'] = keyword;

      final endpoint = (categoryId != null && categoryId.isNotEmpty)
          ? ApiEndpoints.productsByCategory(categoryId)
          : ApiEndpoints.products;

      print("🔍 Appel API: $endpoint avec params: $params");

      final res = await _client.dio.get(endpoint, queryParameters: params);
      print("✅ Réponse status: ${res.statusCode}");
      print("📦 Structure réponse: ${res.data.keys}");
      print("📦 data.data: ${res.data['data']}");

      final paged = PagedProducts.fromJson(res.data['data'] as Map<String, dynamic>);
      print("📊 Produits reçus: ${paged.content.length}");

      state = state.copyWith(
        products: refresh || page == 0 ? paged.content : [...state.products, ...paged.content],
        isLoading: false, isLoadingMore: false,
        hasMore: !paged.last, currentPage: page + 1,
      );
    } catch (e, stack) {
      print("❌ Erreur: $e");
      print(stack);
      state = state.copyWith(isLoading: false, isLoadingMore: false,
          error: 'Impossible de charger les produits.');
    }
  }

  Future<void> refresh({String? keyword, String? categoryId}) =>
      load(keyword: keyword, categoryId: categoryId, refresh: true);

  Future<void> loadMore({String? keyword, String? categoryId}) {
    if (!state.hasMore) return Future.value();
    return load(keyword: keyword, categoryId: categoryId);
  }

}