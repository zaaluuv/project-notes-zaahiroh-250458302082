import 'package:cloud_firestore/cloud_firestore.dart';

class NoteModel {
  String? id;
  String title;
  String content;
  String? imageUrl;
  DateTime createdAt;
  String userId;

  NoteModel({
    this.id,
    required this.title,
    required this.content,
    this.imageUrl,
    required this.createdAt,
    required this.userId,
  });

  factory NoteModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return NoteModel(
      id: doc.id,
      title: data['title'] ?? '',
      content: data['content'] ?? '',
      imageUrl: data['imageUrl'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      userId: data['userId'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'content': content,
      'imageUrl': imageUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'userId': userId,
    };
  }
}