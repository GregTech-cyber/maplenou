class Review {
  final String  id;
  final String  userId;
  final String  userName;
  final int     rating;       // 1–5
  final String? comment;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.userId,
    required this.userName,
    required this.rating,
    this.comment,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> j) => Review(
    id:        j['id']       as String,
    userId:    j['userId']   as String,
    userName:  j['userName'] as String,
    rating:    j['rating']   as int,
    comment:   j['comment']  as String?,
    createdAt: DateTime.parse(j['createdAt'] as String),
  );
}

class ReviewSummary {
  final double        average;
  final int           total;
  final Map<int, int> distribution; // {5: 12, 4: 5, 3: 2, 2: 1, 1: 0}

  const ReviewSummary({
    required this.average,
    required this.total,
    required this.distribution,
  });

  factory ReviewSummary.fromJson(Map<String, dynamic> j) {
    final dist = <int, int>{};
    for (int i = 1; i <= 5; i++) {
      dist[i] = (j['distribution']?['$i'] as int?) ?? 0;
    }
    return ReviewSummary(
      average:      (j['average']  as num?)?.toDouble() ?? 0,
      total:        j['total']     as int? ?? 0,
      distribution: dist,
    );
  }
}

class ReviewRequest {
  final int     rating;
  final String? comment;

  const ReviewRequest({required this.rating, this.comment});

  Map<String, dynamic> toJson() => {
    'rating':  rating,
    if (comment != null && comment!.isNotEmpty) 'comment': comment,
  };
}