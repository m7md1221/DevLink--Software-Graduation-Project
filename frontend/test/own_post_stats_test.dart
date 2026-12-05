import 'package:devlink/models/post_model.dart';
import 'package:devlink/pages/Customer/customer_home_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PostModel post(int id, int userId, int likes) => PostModel.fromJson({'id': id, 'userId': userId, 'likeCount': likes});

  test('your stats count only your own posts and their likes, not the whole feed', () {
    final feed = [post(1, 7, 2), post(2, 3, 9), post(3, 7, 1), post(4, 5, 4)];
    final stats = ownPostStats(feed, 7);
    expect(stats.posts, 2);
    expect(stats.likes, 3);
  });

  test('someone with no posts in the feed sees zero', () {
    final stats = ownPostStats([post(1, 3, 5)], 7);
    expect(stats.posts, 0);
    expect(stats.likes, 0);
  });
}
