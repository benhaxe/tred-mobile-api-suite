import 'package:cloud_firestore/cloud_firestore.dart';

class AppFirestoreService {
  AppFirestoreService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<void> set({
    required String path,
    required Map<String, dynamic> data,
    SetOptions? options,
  }) async {
    await _db.doc(path).set(data, options);
  }

  Future<DocumentSnapshot<Object?>> get({
    required String path,
    GetOptions? options,
  }) async {
    return _db.doc(path).get(options);
  }

  Query<Map<String, dynamic>> query({required String path}) => _db.collection(path);

  Future<List<T>> getDatas<T>({
    required String path,
    required T Function(Map<String, dynamic> data) builder,
    Query<Map<String, dynamic>> Function(Query<Map<String, dynamic>> query)? queryBuilder,
    int Function(T lhs, T rhs)? sort,
  }) async {
    Query<Map<String, dynamic>> q = _db.collection(path);
    if (queryBuilder != null) q = queryBuilder(q);
    final snapshots = await q.get();
    final data = snapshots.docs.map((e) => builder(e.data())).toList();
    if (sort != null) data.sort(sort);
    return data;
  }

  Future<void> deleteData({required String path}) async => _db.doc(path).delete();

  Stream<T> documentListener<T>({
    required String path,
    required T Function(Map<String, dynamic> data, String id) builder,
  }) {
    return _db.doc(path).snapshots().map(
          (event) => builder(event.data() as Map<String, dynamic>, event.id),
        );
  }

  Stream<List<T>> collectionListener<T>({
    required String path,
    required T Function(Map<String, dynamic> data) builder,
    Query<Map<String, dynamic>> Function(Query<Map<String, dynamic>> query)? queryBuilder,
    int Function(T lhs, T rhs)? sort,
  }) {
    Query<Map<String, dynamic>> q = _db.collection(path);
    if (queryBuilder != null) q = queryBuilder(q);
    return q.snapshots().map((snapshot) {
      final result = snapshot.docs.map((d) => builder(d.data())).toList();
      if (sort != null) result.sort(sort);
      return result;
    });
  }
}
