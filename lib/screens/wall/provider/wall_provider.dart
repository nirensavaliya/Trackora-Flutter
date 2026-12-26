import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/api_service.dart';
import '../../../core/storage/local_storage.dart';
import '../../../data/models/comment_model.dart';
import '../../../data/models/holiday_model.dart';
import '../../../data/models/post_model.dart';
import '../../../data/models/reaction_model.dart';

class WallProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  List<HolidayModel> holidays = [];
  bool isLoading = false;
  String? error;

  List<PostModel> posts = [];
  bool isPostsLoading = false;
  String? postsError;

  List<PostModel> announcements = [];
  bool isAnnouncementsLoading = false;
  String? announcementsError;
  // Comments are cached separately for each post.
  final Map<String, List<CommentModel>> commentsByPost = {};

  String get _token =>
      GetStorageData.readString(GetStorageData.token)?.toString() ?? '';

  Map<String, String> get _authHeader {
    final token = _token;
    return token.isEmpty ? {} : {'Authorization': 'Bearer $token'};
  }

  // ---------------- POSTS API ----------------

  Future<void> getPosts() async {
    isPostsLoading = true;
    postsError = null;
    notifyListeners();

    try {
      final res = await _api.postRequest(
        ApiConstants.postsList,
        data: <String, dynamic>{},
        headers: _authHeader,
      );

      _ensureOk(res, 'Failed to load posts');

      final body = res.data;
      final raw = body is Map ? body['data'] : null;

      final List list = raw is List
          ? raw
          : raw is Map && raw['items'] is List
          ? raw['items'] as List
          : [];

      posts = list
          .whereType<Map>()
          .map((item) => PostModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      postsError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('POSTS ERROR: $postsError');
    } finally {
      isPostsLoading = false;
      notifyListeners();
    }
  }

  Future<void> createPost({required String content}) async {
    final html = const HtmlEscape(
      HtmlEscapeMode.element,
    ).convert(content.trim()).replaceAll('\n', '<br>');

    final res = await _api.postRequest(
      ApiConstants.posts,
      data: {
        'post_description': '<p>$html</p>',
        'audience_type': 'organization',
        'attachments': [],
      },
      headers: _authHeader,
    );

    _ensureOk(res, 'Failed to publish post');

    await getPosts();
  }

  // ---------------- COMMENTS API ----------------

  Future<List<CommentModel>> getComments(
    String postId, {
    bool isAnnouncement = false,
  }) async {
    if (postId.isEmpty) return [];

    final res = await _api.postRequest(
      ApiConstants.commentsList,
      data: {isAnnouncement ? 'announcement_id' : 'post_id': postId},
      headers: _authHeader,
    );

    _ensureOk(res, 'Failed to load comments');

    final body = res.data;
    final raw = body is Map ? body['data'] : null;

    final List list = raw is List
        ? raw
        : raw is Map && raw['items'] is List
        ? raw['items'] as List
        : [];

    final result = list
        .whereType<Map>()
        .map((item) => CommentModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    commentsByPost[postId] = result;

    return result;
  }

  Future<void> addComment({
    required String postId,
    required String content,
    bool isAnnouncement = false,
  }) async {
    if (postId.isEmpty) {
      throw Exception('Invalid post ID');
    }

    if (content.trim().isEmpty) {
      throw Exception('Please enter a comment');
    }

    final html = const HtmlEscape(
      HtmlEscapeMode.element,
    ).convert(content.trim()).replaceAll('\n', '<br>');

    final res = await _api.postRequest(
      ApiConstants.comments,
      data: {
        isAnnouncement ? 'announcement_id' : 'post_id': postId,
        'content': '<p>$html</p>',
      },
      headers: _authHeader,
    );

    _ensureOk(res, 'Failed to add comment');

    // Refresh comments from the server after successful submission.
    await getComments(postId, isAnnouncement: isAnnouncement);
  }

  // ---------------- HOLIDAYS API ----------------

  Future<void> getHolidays({String? year}) async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final res = await _api.getRequest(
        ApiConstants.holidays,
        queryParams: {if (year != null && year.isNotEmpty) 'year': year},
        headers: _authHeader,
      );

      final body = res.data;

      if (body is! Map || body['success'] == false) {
        throw Exception(
          body is Map
              ? body['message'] ?? 'Failed to load holidays'
              : 'Failed to load holidays',
        );
      }

      final raw = body['data'];

      final List list = raw is List
          ? raw
          : raw is Map && raw['items'] is List
          ? raw['items'] as List
          : [];

      holidays =
          list
              .whereType<Map>()
              .map((e) => HolidayModel.fromJson(Map<String, dynamic>.from(e)))
              .toList()
            ..sort((a, b) => a.date.compareTo(b.date));
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      debugPrint('HOLIDAYS ERROR: $error');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addHoliday({required String date, required String name}) async {
    final res = await _api.postRequest(
      ApiConstants.holidays,
      data: {
        'date': date,
        'name': name.trim(),
        'branchId': null,
        'isOptional': false,
      },
      headers: _authHeader,
    );

    final body = res.data;
    final code = res.statusCode ?? 0;

    final ok =
        code >= 200 && code < 300 && !(body is Map && body['success'] == false);

    if (!ok) {
      final message = body is Map ? body['message']?.toString() : null;
      debugPrint('ADD HOLIDAY ERROR [$code]: $body');

      throw Exception(
        message == null || message.isEmpty ? 'Failed to add holiday' : message,
      );
    }

    await getHolidays();
  }

  void _ensureOk(dynamic res, String fallback) {
    final body = res.data;
    final code = res.statusCode ?? 0;

    final ok =
        code >= 200 && code < 300 && !(body is Map && body['success'] == false);

    if (!ok) {
      final message = body is Map ? body['message']?.toString() : null;
      debugPrint('API ERROR [$code]: $body');

      throw Exception(message == null || message.isEmpty ? fallback : message);
    }
  }

  Future<void> updateHoliday(
    String id, {
    required String date,
    required String name,
  }) async {
    final res = await _api.patchRequest(
      ApiConstants.holidayById(id),
      data: {'date': date, 'name': name.trim()},
      headers: _authHeader,
    );

    _ensureOk(res, 'Failed to update holiday');

    await getHolidays();
  }

  Future<void> deleteHoliday(String id) async {
    final res = await _api.deleteRequest(
      ApiConstants.holidayById(id),
      headers: _authHeader,
    );

    _ensureOk(res, 'Failed to delete holiday');

    holidays.removeWhere((h) => h.id == id);
    notifyListeners();
  }

  // ---------------- REACTIONS API ----------------

  Future<List<ReactionModel>> getReactions(
    String postId, {
    bool isAnnouncement = false,
  }) async {
    final res = await _api.postRequest(
      ApiConstants.reactionsList,
      data: {isAnnouncement ? 'announcement_id' : 'post_id': postId},
      headers: _authHeader,
    );

    _ensureOk(res, 'Failed to load reactions');

    final body = res.data;
    final raw = body is Map ? body['data'] : null;

    final List list = raw is List
        ? raw
        : raw is Map && raw['items'] is List
        ? raw['items'] as List
        : [];

    return list
        .whereType<Map>()
        .map((item) => ReactionModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> addReaction({
    required String postId,
    required String type,
    bool isAnnouncement = false,
  }) async {
    final res = await _api.postRequest(
      ApiConstants.reactions,
      data: {
        isAnnouncement ? 'announcement_id' : 'post_id': postId,
        'reaction_type': type,
      },
      headers: _authHeader,
    );

    _ensureOk(res, 'Failed to add reaction');
  }

  Future<void> getAnnouncements() async {
    isAnnouncementsLoading = true;
    announcementsError = null;
    notifyListeners();

    try {
      final res = await _api.postRequest(
        ApiConstants.announcementsList,
        data: <String, dynamic>{},
        headers: _authHeader,
      );

      _ensureOk(res, 'Failed to load announcements');

      final body = res.data;
      final raw = body is Map ? body['data'] : null;
      final List list = raw is List
          ? raw
          : raw is Map && raw['items'] is List
          ? raw['items'] as List
          : [];

      announcements = list
          .whereType<Map>()
          .map(
            (e) => PostModel.fromAnnouncementJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    } catch (e) {
      announcementsError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('ANNOUNCEMENTS ERROR: $announcementsError');
    } finally {
      isAnnouncementsLoading = false;
      notifyListeners();
    }
  }

  Future<void> createAnnouncement({
    required String title,
    required String description,
    required bool needsAcknowledgement,
  }) async {
    final html = const HtmlEscape(
      HtmlEscapeMode.element,
    ).convert(description.trim()).replaceAll('\n', '<br>');

    final res = await _api.postRequest(
      ApiConstants.announcements,
      data: {
        'announcement_title': title.trim(),
        'announcement_description': '<p>$html</p>',
        'announcement_type': 'general',
        'needs_acknowledgement': needsAcknowledgement,
        'audience_type': 'organization',
        'publish_now': true,
      },
      headers: _authHeader,
    );

    _ensureOk(res, 'Failed to publish announcement');

    await getAnnouncements();
  }
}
