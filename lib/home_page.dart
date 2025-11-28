import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';
import 'service.dart';
import 'cloudinary_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final service = ItemService();
  final cloud = CloudinaryService();

  bool showFavorites = false;
  File? selectedImageFile;
  String? selectedImageUrl;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],

      appBar: AppBar(
        backgroundColor: Colors.teal,
        title: const Text("Firebase Sumalan"),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: Icon(
              showFavorites ? Icons.favorite : Icons.favorite_border,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() => showFavorites = !showFavorites);
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => AuthService().signOut(),
          ),
        ],
      ),

      body: StreamBuilder(
        stream: service.getItems(onlyFavorites: showFavorites),
        builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            children: snapshot.data!.docs.map((item) {
              final id = item.id;
              final data = item.data() as Map<String, dynamic>;

              return Card(
                child: ListTile(
                  leading: data['image_url'] != null
                      ? Image.network(
                          data['image_url'],
                          height: 60,
                          width: 60,
                          fit: BoxFit.cover,
                        )
                      : const Icon(Icons.image, size: 40),

                  title: Text(data['name']),
                  subtitle: Text("Quantity: ${data['quantity']}"),

                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          data['isFavorite']
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: Colors.red,
                        ),
                        onPressed: () =>
                            service.toggleFavorite(id, data['isFavorite']),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => openEditDialog(context, item),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => service.deleteItem(id),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),

      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () => openAddDialog(context),
      ),
    );
  }

  void openAddDialog(BuildContext context) {
    TextEditingController nameCtrl = TextEditingController();
    TextEditingController qtyCtrl = TextEditingController();

    File? selectedImageFile;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text("Add item"),

              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: "Name"),
                    ),

                    TextField(
                      controller: qtyCtrl,
                      decoration: const InputDecoration(labelText: "Quantity"),
                    ),

                    const SizedBox(height: 15),

                    ElevatedButton(
                      onPressed: () async {
                        final file = await CloudinaryService().pickImage();
                        if (file != null) {
                          setState(() {
                            selectedImageFile = file;
                          });
                        }
                      },
                      child: const Text("Pick Image"),
                    ),

                    if (selectedImageFile != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Image.file(
                          selectedImageFile!,
                          height: 120,
                          fit: BoxFit.cover,
                        ),
                      ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),

                ElevatedButton(
                  onPressed: () async {
                    await service.addItem(
                      nameCtrl.text,
                      int.parse(qtyCtrl.text),
                      selectedImageFile,
                    );

                    Navigator.pop(context);
                  },
                  child: const Text("Add"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void openEditDialog(BuildContext context, DocumentSnapshot item) {
    TextEditingController nameCtrl = TextEditingController(text: item['name']);
    TextEditingController qtyCtrl = TextEditingController(
      text: item['quantity'].toString(),
    );

    String? existingImage = item['image_url'];
    File? newImage;

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Edit item"),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: "Name"),
                ),
                TextField(
                  controller: qtyCtrl,
                  decoration: const InputDecoration(labelText: "Quantity"),
                ),
                const SizedBox(height: 10),

                ElevatedButton(
                  onPressed: () async {
                    newImage = await cloud.pickImage();
                    setState(() {});
                  },
                  child: const Text("Change Image"),
                ),

                if (newImage != null)
                  Image.file(newImage!, height: 120)
                else if (existingImage != null)
                  Image.network(existingImage, height: 120),
              ],
            ),
          ),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                String? url = existingImage;

                if (newImage != null) {
                  url = await cloud.uploadImage(newImage!);
                }

                await service.updateItem(
                  item.id,
                  nameCtrl.text,
                  int.parse(qtyCtrl.text),
                  url,
                );

                Navigator.pop(context);
              },
              child: const Text("Update"),
            ),
          ],
        );
      },
    );
  }
}
