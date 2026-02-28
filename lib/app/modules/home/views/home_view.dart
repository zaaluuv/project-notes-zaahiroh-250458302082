import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:my_notes_app/app/data/services/firestore_service.dart';
import '../controllers/home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  void _showAddNoteDialog(BuildContext context) {
    final titleController = controller.titleController;
    final contentController = controller.contentController;

    titleController.clear();
    contentController.clear();

    Get.dialog(
      AlertDialog(
        title: Text('Tambah Catatan Baru'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: InputDecoration(labelText: 'Judul'),
            ),
            TextField(
              controller: contentController,
              decoration: InputDecoration(labelText: 'Isi Catatan'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: Text('Batal')),
          ElevatedButton(
            onPressed: () {
              if (titleController.text.isNotEmpty && contentController.text.isNotEmpty) {
                controller.addNote();
                Get.back();
              }
            },
            child: Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Catatan Saya'),
        actions: [
          IconButton(icon: Icon(Icons.logout), onPressed: controller.logout),
        ],
      ),
      body: Obx(() {
        if (controller.notes.isEmpty) {
          return Center(child: Text('Belum ada catatan.'));
        }
        return ListView.builder(
          itemCount: controller.notes.length,
          itemBuilder: (context, index) {
            final note = controller.notes[index];
            return ListTile(
              title: Text(note.title),
              subtitle: Text(note.content),
              trailing: IconButton(
                icon: Icon(Icons.delete, color: Colors.red),
                onPressed: () {
                  Get.find<FirestoreService>().deleteNote(note.id!);
                },
              ),
            );
          },
        );
      }),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddNoteDialog(context),
        child: Icon(Icons.add),
      ),
    );
  }
}
