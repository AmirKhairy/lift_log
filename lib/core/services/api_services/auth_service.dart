import 'dart:async';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:lift_log/core/extensions/localization_extension.dart';
import 'package:lift_log/core/services/notification_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _client = Supabase.instance.client;
  User? get currentUser => _client.auth.currentUser;

  Future<User> login({required String email, required String password}) async {
    try {
      final authResult = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      return authResult.user!;
    } catch (e) {
      rethrow;
    }
  }

  Future<User?> loginWithGoogle() async {
    try {
      final webClientId = dotenv.env['WEB_CLIENT_ID'] ?? '';

      final iosClientId = dotenv.env['IOS_CLIENT_ID'] ?? '';

      final GoogleSignIn signIn = GoogleSignIn.instance;

      await signIn.initialize(
        clientId: iosClientId,
        serverClientId: webClientId,
      );

      final googleAccount = await signIn.authenticate();

      final googleAuthentication = googleAccount.authentication;
      final idToken = googleAuthentication.idToken;

      if (idToken == null) {
        throw 'no_id_token'.tr;
      }

      final authResult = await Supabase.instance.client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );

      return authResult.user!;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }

      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> isProfileCompleted(String userId) async {
    try {
      final profile = await _client
          .from('profiles')
          .select('age')
          .eq('id', userId)
          .maybeSingle();

      if (profile == null) return false;

      return profile['age'] != null;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateFcmToken({
    required String userId,
    required String token,
  }) async {
    await _client
        .from('profiles')
        .update({
          'fcm_token': token,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', userId);
  }

  Future<void> clearFcmToken(String userId) async {
    await _client
        .from('profiles')
        .update({
          'fcm_token': null,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', userId);
  }

  Future<void> logout() async {
    try {
      final userId = currentUser?.id;
      if (userId != null) {
        await NotificationService.instance.unsubscribeFromTopic();
        await clearFcmToken(userId);
      }
      await _client.auth.signOut();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteAccount() async {
    try {
      final userId = currentUser?.id;
      if (userId == null) {
        throw StateError('There is no authenticated user to delete.');
      }

      await NotificationService.instance.unsubscribeFromTopic();
      await clearFcmToken(userId);
      await _deleteUserMachineImages(userId);
      await _client.rpc('delete_user');
      await _client.auth.signOut();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _deleteUserMachineImages(String userId) async {
    const bucketName = 'machine-images';
    final storage = _client.storage.from(bucketName);
    final filePaths = <String>{};

    final machines = await _client
        .from('machines')
        .select('image_url')
        .eq('user_id', userId);

    for (final machine in machines) {
      final imagePath = _machineImagePath(machine['image_url'] as String?);
      if (imagePath != null && imagePath.startsWith('$userId/')) {
        filePaths.add(imagePath);
      }
    }

    filePaths.addAll(await _listStorageFilePaths(storage, userId));

    final paths = filePaths.toList();
    for (var start = 0; start < paths.length; start += 100) {
      final end = (start + 100).clamp(0, paths.length);
      await storage.remove(paths.sublist(start, end));
    }

    final remainingFiles = await _listStorageFilePaths(storage, userId);
    if (remainingFiles.isNotEmpty) {
      throw StateError(
        'Could not delete all machine images for the current user.',
      );
    }
  }

  String? _machineImagePath(String? imageUrl) {
    if (imageUrl == null || imageUrl.trim().isEmpty) return null;

    final segments = Uri.tryParse(imageUrl)?.pathSegments;
    if (segments == null) return null;

    final bucketIndex = segments.indexOf('machine-images');
    if (bucketIndex == -1 || bucketIndex == segments.length - 1) return null;

    return segments.sublist(bucketIndex + 1).join('/');
  }

  Future<List<String>> _listStorageFilePaths(
    StorageFileApi storage,
    String directory,
  ) async {
    const pageSize = 100;
    final paths = <String>[];
    var offset = 0;

    while (true) {
      final entries = await storage.list(
        path: directory,
        searchOptions: SearchOptions(limit: pageSize, offset: offset),
      );

      if (entries.isEmpty) break;

      for (final entry in entries) {
        final entryPath = '$directory/${entry.name}';
        if (entry.id == null) {
          paths.addAll(await _listStorageFilePaths(storage, entryPath));
        } else {
          paths.add(entryPath);
        }
      }

      if (entries.length < pageSize) break;
      offset += entries.length;
    }

    return paths;
  }

  Future<User> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required int age,
    required double height,
    required double weight,
    required String gender,
  }) async {
    try {
      final authResult = await _client.auth.signUp(
        email: email,
        password: password,
        data: {
          'name': name,
          'age': age,
          'height': height,
          'weight': weight,
          'gender': gender,
        },
      );

      return authResult.user!;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> registerWithGoogle({
    required String userId,
    required String name,
    required int age,
    required double height,
    required double weight,
    required String gender,
  }) async {
    try {
      await _client.from('profiles').upsert({
            'id': userId,
            'name': name,
            'age': age,
            'height': height,
            'weight': weight,
            'gender': gender,
          });
    } catch (e) {
      rethrow;
    }
  }

  Future<void> sendResetPasswordEmail(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email,
        redirectTo: 'liftlog://reset-password',
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updatePassword(String password) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: password));
    } catch (e) {
      rethrow;
    }
  }

  Future<void> verifyCurrentPassword(String password) async {
    try {
      final email = currentUser?.email;
      if (email == null) {
        throw StateError('The current user does not have an email address.');
      }

      await _client.auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (_) {
      throw AuthException('invalid_current_password'.tr);
    } catch (e) {
      rethrow;
    }
  }
}
