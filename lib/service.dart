import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'cloudinary_service.dart';

class ItemService {
  final CollectionReference items = FirebaseFirestore.instance.collection(
    'items',
  );

  final cloud = CloudinaryService();

  Future addItem(String name, int quantity, File? imageFile) async {
    String? imageUrl;

    if (imageFile != null) {
      imageUrl = await cloud.uploadImage(imageFile);
    }

    return await items.add({
      'name': name,
      'quantity': quantity,
      'isFavorite': false,
      'image_url': imageUrl,
      'timestamp': DateTime.now(),
    });
  }

  Stream<QuerySnapshot> getItems({bool onlyFavorites = false}) {
    if (onlyFavorites) {
      return items.where('isFavorite', isEqualTo: true).snapshots();
    }
    return items.orderBy('timestamp', descending: true).snapshots();
  }

  Future updateItem(
    String id,
    String name,
    int quantity,
    String? imageUrl,
  ) async {
    return await items.doc(id).update({
      'name': name,
      'quantity': quantity,
      'image_url': imageUrl,
    });
  }

  Future toggleFavorite(String id, bool current) async {
    return await items.doc(id).update({'isFavorite': !current});
  }

  Future deleteItem(String id) async {
    return await items.doc(id).delete();
  }
}
