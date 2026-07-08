import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/exceptions.dart';
import '../../models/user_model.dart';
import '../../models/bookmark_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> saveUser(UserModel user) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .set(user.toJson());
    } on FirebaseException catch (e) {
      throw ServerException(message: e.message ?? 'Failed to save user');
    }
  }

  Future<UserModel?> getUser(String uid) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .get();
      if (doc.exists) {
        return UserModel.fromJson(doc.data()!);
      }
      return null;
    } on FirebaseException catch (e) {
      throw ServerException(message: e.message ?? 'Failed to get user');
    }
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .update(data);
    } on FirebaseException catch (e) {
      throw ServerException(message: e.message ?? 'Failed to update user');
    }
  }

  Future<void> addBookmark(String uid, BookmarkModel bookmark) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection(AppConstants.bookmarksCollection)
          .doc(_docId(bookmark.articleId))
          .set(bookmark.toJson());
    } on FirebaseException catch (e) {
      throw ServerException(message: e.message ?? 'Failed to add bookmark');
    }
  }

  Future<void> removeBookmark(String uid, String articleId) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection(AppConstants.bookmarksCollection)
          .doc(_docId(articleId))
          .delete();
    } on FirebaseException catch (e) {
      throw ServerException(
          message: e.message ?? 'Failed to remove bookmark');
    }
  }

  Future<List<BookmarkModel>> getBookmarks(String uid) async {
    try {
      final snapshot = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection(AppConstants.bookmarksCollection)
          .orderBy('savedAt', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => BookmarkModel.fromJson(doc.data()))
          .toList();
    } on FirebaseException catch (e) {
      throw ServerException(message: e.message ?? 'Failed to get bookmarks');
    }
  }

  Future<bool> isBookmarked(String uid, String articleId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection(AppConstants.bookmarksCollection)
          .doc(_docId(articleId))
          .get();
      return doc.exists;
    } on FirebaseException {
      return false;
    }
  }

  Future<void> addToHistory(String uid, BookmarkModel item) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection(AppConstants.historyCollection)
          .doc(_docId(item.articleId))
          .set(item.toJson());
    } on FirebaseException catch (e) {
      throw ServerException(
          message: e.message ?? 'Failed to add to history');
    }
  }

  Future<List<BookmarkModel>> getHistory(String uid) async {
    try {
      final snapshot = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection(AppConstants.historyCollection)
          .orderBy('savedAt', descending: true)
          .limit(100)
          .get();
      return snapshot.docs
          .map((doc) => BookmarkModel.fromJson(doc.data()))
          .toList();
    } on FirebaseException catch (e) {
      throw ServerException(message: e.message ?? 'Failed to get history');
    }
  }

  Future<void> removeFromHistory(String uid, String articleId) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection(AppConstants.historyCollection)
          .doc(_docId(articleId))
          .delete();
    } on FirebaseException catch (e) {
      throw ServerException(
          message: e.message ?? 'Failed to remove history item');
    }
  }

  Future<void> clearHistory(String uid) async {
    try {
      final snapshot = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection(AppConstants.historyCollection)
          .get();
      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
    } on FirebaseException catch (e) {
      throw ServerException(
          message: e.message ?? 'Failed to clear history');
    }
  }

  Future<void> saveFcmToken(String uid, String token) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .set({'fcmToken': token}, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      debugPrint('Failed to save FCM token: $e');
    }
  }

  Future<void> removeFcmToken(String uid) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .update({'fcmToken': FieldValue.delete()});
    } on FirebaseException catch (e) {
      debugPrint('Failed to remove FCM token: $e');
    }
  }

  Future<void> savePreferences(String uid, List<String> interests) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .set({'interests': interests}, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw ServerException(
          message: e.message ?? 'Failed to save preferences');
    }
  }

  String _docId(String url) => base64Url.encode(utf8.encode(url));

  Future<List<String>> getPreferences(String uid) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .get();
      if (doc.exists && doc.data()!.containsKey('interests')) {
        return List<String>.from(doc.data()!['interests'] as List);
      }
      return [];
    } on FirebaseException catch (e) {
      throw ServerException(
          message: e.message ?? 'Failed to get preferences');
    }
  }
}
