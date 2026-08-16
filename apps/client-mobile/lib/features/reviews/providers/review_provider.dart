import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/review_models.dart';

// Summary (note moyenne + distribution)
final reviewSummaryProvider =
FutureProvider.autoDispose.family<ReviewSummary, String>((ref, productId) async {
  final res = await ref.read(dioClientProvider).dio.get(
      '${ApiEndpoints.reviews(productId)}/summary');
  return ReviewSummary.fromJson(res.data['data'] as Map<String, dynamic>);
});

// Liste des avis
sealed class ReviewsState { const ReviewsState(); }
class ReviewsLoading extends ReviewsState { const ReviewsLoading(); }
class ReviewsLoaded  extends ReviewsState {
  final List<Review> reviews;
  final bool         hasMore;
  const ReviewsLoaded(this.reviews, {this.hasMore = false});
}
class ReviewsError extends ReviewsState {
  final String message;
  const ReviewsError(this.message);
}

final reviewsProvider =
StateNotifierProvider.autoDispose
    .family<ReviewsNotifier, ReviewsState, String>((ref, productId) {
  return ReviewsNotifier(ref.read(dioClientProvider), productId);
});

class ReviewsNotifier extends StateNotifier<ReviewsState> {
  final DioClient _client;
  final String    _productId;
  int _page = 0;

  ReviewsNotifier(this._client, this._productId)
      : super(const ReviewsLoading()) {
    fetch();
  }

  Future<void> fetch({bool refresh = false}) async {
    if (refresh) _page = 0;
    if (_page == 0) state = const ReviewsLoading();

    try {
      final res = await _client.dio.get(
        ApiEndpoints.reviews(_productId),
        queryParameters: {'page': _page, 'size': 10},
      );
      final body    = res.data['data'] as Map<String, dynamic>;
      final content = (body['content'] as List)
          .map((e) => Review.fromJson(e as Map<String, dynamic>))
          .toList();
      final hasMore = !(body['last'] as bool? ?? true);

      final existing = (state is ReviewsLoaded && !refresh)
          ? (state as ReviewsLoaded).reviews
          : <Review>[];

      state = ReviewsLoaded([...existing, ...content], hasMore: hasMore);
      _page++;
    } catch (_) {
      state = const ReviewsError('Impossible de charger les avis.');
    }
  }

  Future<void> submit(ReviewRequest req) async {
    await _client.dio.post(
      ApiEndpoints.reviews(_productId),
      data: req.toJson(),
    );
    fetch(refresh: true);
  }
}