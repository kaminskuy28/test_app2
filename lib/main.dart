import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:test_app2/screens/GymBookingScheduleScreen.dart';
import 'package:test_app2/screens/admin_gym_list_screen.dart';
import 'screens/login_screen.dart';
import 'package:intl/intl.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  tz.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Europe/Kyiv'));
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Бронювання Спортивних Залів',
      locale: Locale('uk', 'UA'),
      supportedLocales: [
        Locale('uk', 'UA'),
      ],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
      ),
      home: AuthWrapper(), // Використовуємо обгортку для визначення, що показувати
    );
  }
}

class AuthWrapper extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final user = snapshot.data;

        if (user == null) {
          return LoginScreen(); // Якщо користувач не авторизований
        }

        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            // Якщо документ ще не створено після реєстрації — вихід
            if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
              // Вийти з акаунту і змусити авторизуватись заново
              FirebaseAuth.instance.signOut();
              return LoginScreen();
            }

            final role = userSnapshot.data!.get('role');

            if (role == 'admin') {
              return AdminGymListScreen();
            } else {
              return GymBookingHome();
            }
          },
        );
      },
    );
  }
}



class GymBookingHome extends StatelessWidget {
  const GymBookingHome({super.key});

  Future<List<Gym>> fetchGyms() async {
    final snapshot = await FirebaseFirestore.instance.collection('gyms').get();
    return snapshot.docs.map((doc) => Gym.fromFirestore(doc)).toList();
  }

  String formatDateTime(DateTime dateTime) {
    // Форматуємо дату та час з українською локалізацією
    return DateFormat('yyyy-MM-dd HH:mm', 'uk').format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Бронювання Спортзалів'),
        backgroundColor: Colors.green,
        actions: [
          IconButton(
            icon: Icon(Icons.exit_to_app), // Іконка для виходу
            onPressed: () async {
              await FirebaseAuth.instance.signOut(); // Вихід з акаунта
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => LoginScreen()), // Перехід на екран входу
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<List<Gym>>(
        future: fetchGyms(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Помилка: ${snapshot.error}'));
          }
          final gyms = snapshot.data ?? [];
          if (gyms.isEmpty) {
            return const Center(child: Text('Немає доступних залів'));
          }
          return ListView.builder(
            itemCount: gyms.length,
            itemBuilder: (context, index) {
              final gym = gyms[index];
              return Card(
                margin: const EdgeInsets.all(10),
                elevation: 4,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    gym.imageUrls.isNotEmpty
                        ? CachedNetworkImage(
                      imageUrl: gym.imageUrls[0],
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const CircularProgressIndicator(),
                      errorWidget: (context, url, error) => const Icon(Icons.error),
                    )
                        : const SizedBox(
                        height: 180,
                        child: Center(child: Text('Зображення відсутнє'))),
                    ListTile(
                      title: Text(gym.name),
                      subtitle: Text("Спорт: ${gym.sportType}"),
                      trailing: ElevatedButton(
                        child: const Text('Деталі'),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  GymDetailsScreen(gym: gym),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}


class Gym {
  final String name;
  final String sportType;
  final List<String> imageUrls;
  final String description;

  Gym({
    required this.name,
    required this.sportType,
    required this.imageUrls,
    required this.description,
  });
  factory Gym.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Gym(
      name: data['name'] ?? '',
      sportType: data['sportType'] ?? '',
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      description: data['description'] ?? '',
    );
  }
}

class GymDetailsScreen extends StatelessWidget {
  final Gym gym;

  const GymDetailsScreen({super.key, required this.gym});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(gym.name),
        backgroundColor: Colors.green,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Тут замінюємо одне зображення на галерею
            SizedBox(
              height: 200,
              child: PageView.builder(
                itemCount: gym.imageUrls.length,
                itemBuilder: (context, index) {
                  return CachedNetworkImage(
                    imageUrl: gym.imageUrls[index],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                    errorWidget: (context, url, error) => const Icon(Icons.error),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Text(
              gym.name,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              "Тип спорту: ${gym.sportType}",
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              gym.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BookingScreen(gym: gym),
                  ),
                );
              },
              child: const Text("Забронювати"),
            ),
          ],
        ),
      ),
    );
  }
}


class BookingScreen extends StatefulWidget {
  final Gym gym;

  const BookingScreen({super.key, required this.gym});

  @override
  _BookingScreenState createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  DateTime _selectedDate = tz.TZDateTime.now(tz.local);
  TimeOfDay _selectedTime = TimeOfDay.now();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 30)),
    );

    if (picked != null) {
      tz.initializeTimeZones();
      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);

      final selectedDateTime = tz.TZDateTime(
        tz.local,
        picked.year,
        picked.month,
        picked.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      if (selectedDateTime.isBefore(now)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не можна вибрати минулий час!')),
        );
        return;
      }

      setState(() {
        _selectedDate = picked;
      });
    }
  }


  Future<void> _selectTime(BuildContext context) async {
    tz.initializeTimeZones();

    final kyiv = tz.getLocation('Europe/Kyiv');
    tz.setLocalLocation(kyiv);

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      final now = tz.TZDateTime.now(tz.local);
      final selectedDateTime = tz.TZDateTime(
        tz.local,
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        picked.hour,
        picked.minute,
      );

      // порівнюємо лише з TZDateTime
      if (selectedDateTime.isBefore(now)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Неможливо вибрати час у минулому'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        _selectedTime = picked;
      });
    }
  }



  Future<void> _sendBookingConfirmationEmail(String recipientEmail) async {
    String username = 'qaws123344@gmail.com'; // Твоя пошта
    String password = 'tfjl awwy wylc rlay'; // Твій app password

    final smtpServer = gmail(username, password);

    final message = Message()
      ..from = Address(username, 'Booking App')
      ..recipients.add(recipientEmail)
      ..subject = 'Підтвердження Бронювання'
      ..text = 'Ви забронювали зал "${widget.gym.name}" на ${_selectedDate.toLocal().toString().split(' ')[0]} о ${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}. Дякуємо!\n'
          'Ваш номер телефону: ${_phoneController.text}';

    try {
      await send(message, smtpServer);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Лист надіслано успішно!')),
      );
      Navigator.pop(context); // Повернутись назад
    } on MailerException catch (e) {
      print('Помилка при надсиланні: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Помилка при відправці листа. Перевірте налаштування пошти.')),
      );
    }
  }

  Future<bool> isTimeSlotAvailable(DateTime selectedDateTime) async {
    final selectedUtc = selectedDateTime.toUtc(); // Переводимо в UTC
    final start = selectedUtc; // Початок бронювання
    final end = selectedUtc.add(const Duration(hours: 2)); // Кінець бронювання через 2 години

    final nowUtc = DateTime.now().toUtc(); // Поточний час у UTC

    final querySnapshot = await FirebaseFirestore.instance
        .collection('bookings')
        .where('gymName', isEqualTo: widget.gym.name)
        .get();

    final futureBookings = querySnapshot.docs.where((doc) {
      final bookingUtc = (doc['dateTime'] as Timestamp).toDate().toUtc(); // Перекладаємо в UTC
      return bookingUtc.isAfter(nowUtc);
    }).toList();

    for (var doc in futureBookings) {
      final bookingTime = (doc['dateTime'] as Timestamp).toDate().toUtc(); // Отримуємо час бронювання
      final bookingStart = bookingTime; // Початок поточного бронювання
      final bookingEnd = bookingTime.add(const Duration(hours: 2)); // Кінець поточного бронювання через 2 години

      // Перевірка на перекриття
      if (start.isBefore(bookingEnd) && end.isAfter(bookingStart)) {
        print('Конфлікт: $start - $end з бронюванням $bookingStart - $bookingEnd');
        return false; // Конфлікт
      }
    }

    return true; // Без конфлікту
  }




  Future<void> saveBookingToFirestore(DateTime dateTime) async {
    await FirebaseFirestore.instance.collection('bookings').add({
      'gymName': widget.gym.name,
      'email': _emailController.text.trim(),
      'phone': _phoneController.text.trim(),
      'dateTime': Timestamp.fromDate(dateTime.toUtc()),
      'dateTimeEnd':Timestamp.fromDate(dateTime.toUtc().add(const Duration(hours: 2))),
      'createdAt': Timestamp.now(),
    });
  }




  Future<void> _showConfirmationDialog() async {


    // Все ОК, показуємо діалог підтвердження
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Підтвердження'),
          content: Text(
            'Ви успішно забронювали зал "${widget.gym.name}" на дату ${DateFormat.yMMMMd('uk').format(_selectedDate)}" о ${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}!\nВаш телефон: ${_phoneController.text}',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Закрити діалог
                Navigator.pop(context); // Повернутися назад на екран залу
              },
              child: const Text('ОК'),
            ),
          ],
        );
      },
    );
  }
  Future<bool> _validateAndShowConfirmationDialog() async {
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();

    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
    final phoneRegex = RegExp(r'^\+?[0-9]{10,14}$');

    if (email.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Будь ласка, введіть всю необхідну інформацію!')),
      );
      return false;
    }

    if (!emailRegex.hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Невірний формат email!')),
      );
      return false;
    }

    if (!phoneRegex.hasMatch(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Невірний номер телефону!')),
      );
      return false;
    }

    return true;
  }






  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Бронювання Залу"),
        backgroundColor: Colors.green,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.gym.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 20),
              Text(
                "Виберіть дату:",
                style: Theme.of(context).textTheme.titleMedium,
              ),
              ElevatedButton(
                onPressed: () => _selectDate(context),
                child: Text("Дата: ${_selectedDate.toLocal()}".split(' ')[0]),
              ),
              const SizedBox(height: 20),
              Text(
                "Виберіть час:",
                style: Theme.of(context).textTheme.titleMedium,
              ),
              ElevatedButton(
                onPressed: () => _selectTime(context),
                child: Text("Час:  ${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}"),
              ),
              const SizedBox(height: 20),
              Text(
                "Ваш номер телефону:",
                style: Theme.of(context).textTheme.titleMedium,
              ),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  hintText: 'Введіть номер телефону',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 20),
              Text(
                "Введіть вашу пошту:",
                style: Theme.of(context).textTheme.titleMedium,
              ),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'example@gmail.com',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => GymBookingScheduleScreen(gym: widget.gym),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text("Переглянути заброньований час"),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  final email = _emailController.text.trim();
                  final valid = await _validateAndShowConfirmationDialog();
                  if (!valid) return;



                  final location = tz.local;

                  final selectedDateTime = tz.TZDateTime(
                    location,
                    _selectedDate.year,
                    _selectedDate.month,
                    _selectedDate.day,
                    _selectedTime.hour,
                    _selectedTime.minute,
                  );

                  try {
                    final available = await isTimeSlotAvailable(selectedDateTime);
                    if (!available) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Цей час уже заброньовано. Кожен зал бронюється на дві години.'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    await saveBookingToFirestore(selectedDateTime);

                    try {
                      await _sendBookingConfirmationEmail(email);
                    } catch (e) {
                      print('Помилка при надсиланні листа: $e');
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Помилка надсилання листа. Перевірте email.')),
                      );
                    }

                    _showConfirmationDialog();
                  } catch (e) {
                    print('Помилка під час бронювання: $e');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Помилка: $e')),
                    );
                  }
                },
                child: const Text("Підтвердити бронювання"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

