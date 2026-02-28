import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import '../models/note_model.dart';

class FirestoreService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _notesCollection =>
      _firestore.collection('notes');

  Future<void> addNote(NoteModel note) async {
    try {
      await _notesCollection.add(note.toMap());
      Get.snackbar('Sukses', 'Catatan berhasil ditambahkan');
    } catch (e) {
      Get.snackbar('Error', 'Gagal menambah catatan: $e');
    }
  }

  Stream<List<NoteModel>> getNotesForUser(String userId) {
    return _notesCollection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((QuerySnapshot querySnapshot) {
          return querySnapshot.docs.map((doc) {
            return NoteModel.fromFirestore(doc);
          }).toList();
        });
  }

  Future<void> updateNote(
    String noteId,
    Map<String, dynamic> updatedData,
  ) async {
    try {
      await _notesCollection.doc(noteId).update(updatedData);
      Get.snackbar('Sukses', 'Catatan diperbarui');
    } catch (e) {
      Get.snackbar('Error', 'Gagal memperbarui catatan: $e');
    }
  }

  Future<void> deleteNote(String noteId) async {
    try {
      await _notesCollection.doc(noteId).delete();
      Get.snackbar('Sukses', 'Catatan dihapus');
    } catch (e) {
      Get.snackbar('Error', 'Gagal menghapus catatan: $e');
    }
  }

  Future<List<NoteModel>> searchNotes(String userId, String searchTerm) async {
    var result = await _notesCollection
        .where('userId', isEqualTo: userId)
        .where('title', isGreaterThanOrEqualTo: searchTerm)
        .where('title', isLessThanOrEqualTo: searchTerm + '\uf8ff')
        .get();
    return result.docs.map((doc) => NoteModel.fromFirestore(doc)).toList();
  }
}
