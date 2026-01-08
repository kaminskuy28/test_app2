import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'login_screen.dart';

void main() {
  runApp(MaterialApp(
    home: AdminGymListScreen(),
  ));
}

class AdminGymListScreen extends StatelessWidget {
  const AdminGymListScreen({super.key});

  Future<void> _deleteGym(String gymId, BuildContext context) async {
    try {
      await FirebaseFirestore.instance.collection('gyms').doc(gymId).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Зал видалено успішно')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Помилка видалення: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Усі зали'),
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => LoginScreen()),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('gyms').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Помилка завантаження'));
          if (!snapshot.hasData) return Center(child: CircularProgressIndicator());

          final gyms = snapshot.data!.docs;

          if (gyms.isEmpty) return Center(child: Text('Немає доступних залів'));

          return ListView.builder(
            itemCount: gyms.length,
            itemBuilder: (context, index) {
              final gym = gyms[index];
              final data = gym.data() as Map<String, dynamic>;
              final imageUrls = List<String>.from(data['imageUrls'] ?? []);

              return Card(
                margin: EdgeInsets.all(8),
                child: ListTile(
                  leading: imageUrls.isNotEmpty
                      ? Image.network(imageUrls[0], width: 60, height: 60, fit: BoxFit.cover)
                      : Icon(Icons.image_not_supported),
                  title: Text(data['name'] ?? 'Без назви'),
                  subtitle: Text(data['sportType'] ?? ''),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.book_online, color: Colors.orange),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => GymBookingsScreen(gymId: gym.id, gymName: data['name'],imageUrl: imageUrls.isNotEmpty ? imageUrls[0] : null,),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: Icon(Icons.edit, color: Colors.blue),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditGymScreen(gymId: gym.id, gymData: data),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteGym(gym.id, context),
                      ),
                    ],
                  ),

                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AddGymScreen()), // Переходимо на екран для додавання нового залу
          );
        },
        child: Icon(Icons.add),
        backgroundColor: Colors.green,
      ),
    );
  }
}

class EditGymScreen extends StatelessWidget {
  final String gymId;
  final Map<String, dynamic> gymData;

  EditGymScreen({required this.gymId, required this.gymData});

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _sportTypeController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _imageUrlsController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    _nameController.text = gymData['name'];
    _sportTypeController.text = gymData['sportType'];
    _descriptionController.text = gymData['description'];
    _imageUrlsController.text = gymData['imageUrls'].join(', ');

    return Scaffold(
      appBar: AppBar(title: Text('Редагувати зал')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: _nameController, decoration: InputDecoration(labelText: 'Назва')),
            TextField(controller: _sportTypeController, decoration: InputDecoration(labelText: 'Вид спорту')),
            TextField(controller: _descriptionController, decoration: InputDecoration(labelText: 'Опис'), maxLines: 3),
            TextField(controller: _imageUrlsController, decoration: InputDecoration(labelText: 'URL зображень (через кому)')),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                final updatedData = {
                  'name': _nameController.text.trim(),
                  'sportType': _sportTypeController.text.trim(),
                  'description': _descriptionController.text.trim(),
                  'imageUrls': _imageUrlsController.text.trim().split(',').map((e) => e.trim()).toList(),
                };

                try {
                  await FirebaseFirestore.instance.collection('gyms').doc(gymId).update(updatedData);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Зал оновлено')));
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Помилка оновлення: $e')));
                }
              },
              child: Text('Оновити зал'),
            ),
          ],
        ),
      ),
    );
  }
}

class AddGymScreen extends StatefulWidget {
  @override
  _AddGymScreenState createState() => _AddGymScreenState();
}
class GymBookingsScreen extends StatelessWidget {
  final String gymId;
  final String gymName;
  final String? imageUrl;

  const GymBookingsScreen({required this.gymId, required this.gymName, this.imageUrl,super.key,});

  Future<void> _deleteBooking(String bookingId, BuildContext context) async {
    try {
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).delete();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Бронювання видалено')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Помилка видалення: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Бронювання для "$gymName"')),
      body: FutureBuilder<Map<String, String>>(
        future: _loadUsersMap(),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          if (userSnapshot.hasError) {
            return Center(child: Text('Помилка завантаження користувачів'));
          }

          final usersMap = userSnapshot.data ?? {};

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('bookings')
                .where('gymName', isEqualTo: gymName)
                .orderBy('dateTime')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Center(child: Text('Помилка завантаження бронювань'));
              if (!snapshot.hasData) return Center(child: CircularProgressIndicator());

              final bookings = snapshot.data!.docs;

              if (bookings.isEmpty) return Center(child: Text('Немає бронювань'));

              return ListView.builder(
                itemCount: bookings.length,
                itemBuilder: (context, index) {
                  final booking = bookings[index];
                  final data = booking.data() as Map<String, dynamic>;

                  final email = data['email'] ?? 'Невідомо';
                  final phone = data['phone'] ?? 'Невідомо';
                  final start = (data['dateTime'] as Timestamp).toDate();
                  final fullName = usersMap[email] ?? 'Невідомий користувач';

                  return Card(
                    margin: EdgeInsets.all(8),
                    child: ListTile(
                      title: Text('Користувач: $fullName'),
                      subtitle: Text('Email: $email\nТелефон: $phone\nЗ: $start'),
                      trailing: IconButton(
                        icon: Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteBooking(booking.id, context),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
  Future<Map<String, String>> _loadUsersMap() async {
    final snapshot = await FirebaseFirestore.instance.collection('users').get();
    final Map<String, String> usersMap = {};

    for (var doc in snapshot.docs) {
      final data = doc.data();
      final email = data['email'];
      final fullName = '${data['lastName'] ?? ''} ${data['firstName'] ?? ''} ${data['middleName'] ?? ''}'.trim();

      if (email != null) {
        usersMap[email] = fullName;
      }
    }

    return usersMap;
  }

}

class _AddGymScreenState extends State<AddGymScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _sportTypeController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _imageUrlsController = TextEditingController();

  Future<void> _addGym() async {
    final name = _nameController.text.trim();
    final sportType = _sportTypeController.text.trim();
    final description = _descriptionController.text.trim();
    final imageUrlsRaw = _imageUrlsController.text.trim();

    final imageUrls = imageUrlsRaw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

    if (name.isEmpty || sportType.isEmpty || description.isEmpty || imageUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Будь ласка, заповніть всі поля')));
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('gyms').add({
        'name': name,
        'sportType': sportType,
        'description': description,
        'imageUrls': imageUrls,
        'createdAt': FieldValue.serverTimestamp(), // Додаємо час створення
      });

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Зал додано успішно')));
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Помилка додавання залу: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Додати новий зал')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextField(controller: _nameController, decoration: InputDecoration(labelText: 'Назва')),
              TextField(controller: _sportTypeController, decoration: InputDecoration(labelText: 'Вид спорту')),
              TextField(controller: _descriptionController, decoration: InputDecoration(labelText: 'Опис'), maxLines: 3),
              TextField(
                controller: _imageUrlsController,
                decoration: InputDecoration(labelText: 'URL зображень (через кому)'),
                maxLines: 3,
              ),
              SizedBox(height: 20),
              ElevatedButton(onPressed: _addGym, child: Text('Додати зал')),
            ],
          ),
        ),
      ),
    );
  }
}


