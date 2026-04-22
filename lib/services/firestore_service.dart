import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; 
import '../models/todo_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collection = 'todos';
  final FirebaseAuth _auth = FirebaseAuth.instance; 

  // Lấy User ID hiện tại
  String? get currentUserId => _auth.currentUser?.uid;

  // Stream tất cả todos (Của User hiện tại)
  Stream<List<Todo>> getTodosStream() {
    if (currentUserId == null) return Stream.value([]); // Nếu chưa đăng nhập thì trả về list rỗng
    
    return _db
        .collection(_collection)
        .where('userId', isEqualTo: currentUserId) 
        .orderBy('createdAt', descending: true) 
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Todo.fromFirestore(doc)).toList());
  }

  // Stream todos theo category (Của User hiện tại)
  Stream<List<Todo>> getTodosByCategoryStream(TodoCategory category) {
    if (currentUserId == null) return Stream.value([]);
    
    return _db
        .collection(_collection)
        .where('userId', isEqualTo: currentUserId) 
        .where('category', isEqualTo: category.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Todo.fromFirestore(doc)).toList());
  }

  // Stream todos chưa hoàn thành (Của User hiện tại)
  Stream<List<Todo>> getPendingTodosStream() {
    if (currentUserId == null) return Stream.value([]);

    return _db
        .collection(_collection)
        .where('userId', isEqualTo: currentUserId) 
        .where('isCompleted', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Todo.fromFirestore(doc)).toList());
  }

  // Thêm todo mới
  Future<String> addTodo(Todo todo) async {
    try {
      if (currentUserId == null) throw Exception("Chưa đăng nhập!");
      
      // Đảm bảo todo được thêm có gắn userId
      final todoWithUser = todo.copyWith(userId: currentUserId);
      final docRef = await _db.collection(_collection).add(todoWithUser.toFirestore());
      return docRef.id;
    } catch (e) {
      throw Exception('Không thể thêm todo: $e');
    }
  }

  // Cập nhật todo
  Future<void> updateTodo(Todo todo) async {
    try {
      await _db.collection(_collection).doc(todo.id).update(todo.toFirestore());
    } catch (e) {
      throw Exception('Không thể cập nhật todo: $e');
    }
  }

  // Toggle trạng thái hoàn thành
  Future<void> toggleTodoStatus(String id, bool isCompleted) async {
    try {
      await _db.collection(_collection).doc(id).update({'isCompleted': isCompleted});
    } catch (e) {
      throw Exception('Không thể cập nhật trạng thái: $e');
    }
  }

  // Xóa todo
  Future<void> deleteTodo(String id) async {
    try {
      await _db.collection(_collection).doc(id).delete();
    } catch (e) {
      throw Exception('Không thể xóa todo: $e');
    }
  }

  // Xóa tất cả todos đã hoàn thành của user
  Future<void> deleteCompletedTodos() async {
    if (currentUserId == null) return;
    try {
      final snapshot = await _db
          .collection(_collection)
          .where('userId', isEqualTo: currentUserId) 
          .where('isCompleted', isEqualTo: true)
          .get();

      final batch = _db.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      throw Exception('Không thể xóa todos đã hoàn thành: $e');
    }
  }

  // Lấy thống kê
  Future<Map<String, int>> getStats() async {
    if (currentUserId == null) return {'total': 0, 'completed': 0, 'pending': 0};
    
    try {
      final allDocs = await _db.collection(_collection).where('userId', isEqualTo: currentUserId).get();
      final completedDocs = await _db
          .collection(_collection)
          .where('userId', isEqualTo: currentUserId)
          .where('isCompleted', isEqualTo: true)
          .get();

      return {
        'total': allDocs.docs.length,
        'completed': completedDocs.docs.length,
        'pending': allDocs.docs.length - completedDocs.docs.length,
      };
    } catch (e) {
      return {'total': 0, 'completed': 0, 'pending': 0};
    }
  }
}