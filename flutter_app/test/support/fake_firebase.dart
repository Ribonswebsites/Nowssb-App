// A small stand-in for Firebase used by the meaning-request tests: a signed-in
// user, and a `requests` collection whose writes can be held back (offline)
// and confirmed later, the way Firestore does with a queued write.
import 'dart:async';

import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _options = FirebaseOptions(apiKey: 'k', appId: 'a', messagingSenderId: 'm', projectId: 'p');

class _Core extends FirebasePlatform {
  final _apps = <String, FirebaseAppPlatform>{};
  @override
  List<FirebaseAppPlatform> get apps => _apps.values.toList();
  @override
  Future<FirebaseAppPlatform> initializeApp({String? name, FirebaseOptions? options}) async {
    final n = name ?? defaultFirebaseAppName;
    return _apps[n] ??= FirebaseAppPlatform(n, options ?? _options);
  }

  @override
  FirebaseAppPlatform app([String name = defaultFirebaseAppName]) => _apps[name]!;
}

class _Multi extends MultiFactorPlatform {
  _Multi(super.auth);
}

class _User extends UserPlatform {
  _User(FirebaseAuthPlatform auth)
      : super(
          auth,
          _Multi(auth),
          PigeonUserDetails(
            userInfo: PigeonUserInfo(uid: 'u1', isAnonymous: false, isEmailVerified: true, email: 'a@b.c'),
            providerData: const [],
          ),
        );
}

class _Auth extends FirebaseAuthPlatform {
  _Auth() : super();
  _Auth.delegate(FirebaseApp app) : super(appInstance: app);
  late final _User _user = _User(this);
  bool signedIn = true;

  @override
  FirebaseAuthPlatform delegateFor({required FirebaseApp app}) => _Auth.delegate(app);
  @override
  FirebaseAuthPlatform setInitialValues({
    PigeonUserDetails? currentUser,
    String? languageCode,
  }) =>
      this;
  @override
  UserPlatform? get currentUser => signedIn ? _user : null;
}

/// One stored document plus who is listening to it.
class _Doc {
  Map<String, dynamic>? data;
  bool pending = false;
  final listeners = <_Listener>[];
}

class _Snap extends DocumentSnapshotPlatform {
  _Snap(super.firestore, super.path, super.data, super.metadata);
  @override
  bool get exists => data != null;
}

class _Listener {
  _Listener(this.controller, this.includeMetadataChanges);
  final StreamController<DocumentSnapshotPlatform> controller;
  final bool includeMetadataChanges;
  bool? lastPending;
}

class FakeFirestore {
  final docs = <String, _Doc>{};

  /// When true, a write is kept on the phone (pending) and its future never
  /// completes, like Firestore offline.
  bool offline = false;
  int writes = 0;

  _Doc _doc(String path) => docs.putIfAbsent(path, _Doc.new);

  void _emit(String path, {required bool metadataOnly}) {
    final d = _doc(path);
    for (final l in List.of(d.listeners)) {
      if (metadataOnly && !l.includeMetadataChanges) continue;
      l.lastPending = d.pending;
      l.controller.add(_Snap(
        _Fs.platform,
        path,
        d.data,
        PigeonSnapshotMetadata(hasPendingWrites: d.pending, isFromCache: d.pending),
      ));
    }
  }

  /// The server has now confirmed every held-back write.
  void confirmAll() {
    for (final e in docs.entries) {
      if (e.value.pending) {
        e.value.pending = false;
        _emit(e.key, metadataOnly: true);
      }
    }
  }
}

class _Fs extends FirebaseFirestorePlatform {
  _Fs() : super();
  _Fs.delegate(FirebaseApp app) : super(appInstance: app);
  static final platform = _Fs();
  static final fake = FakeFirestore();

  @override
  FirebaseFirestorePlatform delegateFor({required FirebaseApp app, required String databaseId}) => _Fs.delegate(app);

  @override
  CollectionReferencePlatform collection(String collectionPath) => _Col(this, collectionPath);

  @override
  DocumentReferencePlatform doc(String documentPath) => _Ref(this, documentPath);
}

class _Col extends CollectionReferencePlatform {
  _Col(FirebaseFirestorePlatform fs, String path) : super(fs, path);
  @override
  DocumentReferencePlatform doc([String? path]) => _Ref(firestore, '${this.path}/${path ?? 'auto'}');
}

class _Ref extends DocumentReferencePlatform {
  _Ref(FirebaseFirestorePlatform fs, String path) : super(fs, path);

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) {
    final f = _Fs.fake;
    f.writes++;
    final d = f._doc(path);
    d.data = Map.of(data);
    if (f.offline) {
      d.pending = true;
      f._emit(path, metadataOnly: false);
      return Completer<void>().future; // never answered: the caller times out
    }
    d.pending = false;
    f._emit(path, metadataOnly: false);
    return Future.value();
  }

  @override
  Stream<DocumentSnapshotPlatform> snapshots({
    bool includeMetadataChanges = false,
    required ListenSource listenSource,
  }) {
    late final StreamController<DocumentSnapshotPlatform> c;
    late final _Listener l;
    c = StreamController<DocumentSnapshotPlatform>(onListen: () {
      final d = _Fs.fake._doc(path);
      d.listeners.add(l);
      l.lastPending = d.pending;
      c.add(_Snap(
        _Fs.platform,
        path,
        d.data,
        PigeonSnapshotMetadata(hasPendingWrites: d.pending, isFromCache: d.pending),
      ));
    }, onCancel: () {
      _Fs.fake._doc(path).listeners.remove(l);
    });
    l = _Listener(c, includeMetadataChanges);
    return c.stream;
  }
}

late _Auth _auth;

/// Starts the stand-in Firebase. Call from setUpAll.
Future<FakeFirestore> setUpFakeFirebase() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  FirebasePlatform.instance = _Core();
  await Firebase.initializeApp();
  _auth = _Auth();
  FirebaseAuthPlatform.instance = _auth;
  FirebaseFirestorePlatform.instance = _Fs.platform;
  return _Fs.fake;
}

void fakeSignedIn(bool v) => _auth.signedIn = v;
