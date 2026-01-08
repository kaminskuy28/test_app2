import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../main.dart';

class GymBookingScheduleScreen extends StatelessWidget {
  final Gym gym;

  const GymBookingScheduleScreen({super.key, required this.gym});

  Future<List<Map<String, dynamic>>> fetchBookings() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('bookings')
        .where('gymName', isEqualTo: gym.name)
        .orderBy('dateTime', descending: false)
        .get();

    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Час Бронювань для \"${gym.name}\""),
        backgroundColor: Colors.green,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: fetchBookings(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Помилка: ${snapshot.error}'));
          }

          final bookings = snapshot.data ?? [];
          if (bookings.isEmpty) {
            return const Center(child: Text('Немає бронювань для цього залу.'));
          }

          return ListView.builder(
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final booking = bookings[index];
              final dateTime = (booking['dateTime'] as Timestamp).toDate();
              final endTime = dateTime.add(const Duration(hours: 2));
              final email = booking['email'] ?? '';
              return ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(
                  '${DateFormat('yyyy-MM-dd','uk').format(dateTime)} '
                      '${DateFormat('HH:mm','uk').format(dateTime)} – ${DateFormat('HH:mm','uk').format(endTime)}',
                ),
                subtitle: Text('Email: $email'),
              );
            },
          );
        },
      ),
    );
  }
}
