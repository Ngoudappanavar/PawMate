import 'dart:async';
import 'dart:convert';
import 'dart:typed_data'; 
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:image_picker/image_picker.dart'; // Added for photo upload

// --- FIREBASE IMPORTS ---
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'firebase_options.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  tz.initializeTimeZones();
  const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid);
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  final prefs = await SharedPreferences.getInstance();
  final bool isLoggedIn = prefs.getBool('is_logged_in') ?? false;

  runApp(MyApp(startScreen: isLoggedIn ? const Dashboard() : const MyHomePage()));
}

// --- NOTIFICATION SERVICE ---
class NotificationService {
  static Future<void> schedulePetTask(int id, String name, String type, DateTime scheduledTime) async {
    await flutterLocalNotificationsPlugin.zonedSchedule(
      id, 'PawMate: Time for $name!', 'Time to $type your pet now.',
      tz.TZDateTime.from(scheduledTime, tz.local),
      const NotificationDetails(android: AndroidNotificationDetails('alarm_channel', 'Pet Alarms', importance: Importance.max, priority: Priority.high)),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> showProximityAlert(String petName) async {
    final Int64List vibrationPattern = Int64List.fromList([0, 500, 200, 500]);
    await flutterLocalNotificationsPlugin.show(
      888, 'Hungry Pet Alert! 🐾', '$petName is standing by the food bowl. Open PawMate to feed them!',
      NotificationDetails(android: AndroidNotificationDetails('proximity_channel', 'Pet Proximity', importance: Importance.high, priority: Priority.high, enableVibration: true, vibrationPattern: vibrationPattern)),
    );
  }
}

class MyApp extends StatelessWidget {
  final Widget startScreen;
  const MyApp({super.key, required this.startScreen});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple), useMaterial3: true), home: startScreen);
  }
}

// --- PART 1: LOGIN/REGISTRATION ---
class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});
  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _petCountController = TextEditingController();

  void _finalSave(List<Map<String, dynamic>> petList) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('owner_name', _nameController.text);
    await prefs.setString('phone_number', _phoneController.text);
    await prefs.setString('pets_data', jsonEncode(petList));
    await prefs.setBool('is_logged_in', true);
    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const Dashboard()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        SizedBox.expand(child: Image.asset("assets/login.jpg", fit: BoxFit.cover)),
        Container(color: Colors.black.withOpacity(0.5)),
        PageView(controller: _pageController, physics: const NeverScrollableScrollPhysics(), children: [_buildRegisterPage(), _buildPetCountPage()]),
      ]),
    );
  }

  Widget _buildRegisterPage() => Padding(padding: const EdgeInsets.all(40), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Text("PAWMATE REGISTRATION", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)), const SizedBox(height: 20), _inputBox("Name", _nameController), const SizedBox(height: 10), _inputBox("Phone", _phoneController), const SizedBox(height: 20), ElevatedButton(onPressed: () => _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.ease), child: const Text("Continue"))]));
  Widget _buildPetCountPage() => Padding(padding: const EdgeInsets.all(40), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Text("How many pets do you have?", style: TextStyle(color: Colors.white, fontSize: 20)), const SizedBox(height: 10), _inputBox("Number of Pets", _petCountController, isNumber: true), const SizedBox(height: 20), ElevatedButton(onPressed: _startPetEntry, child: const Text("Enter Pet Details"))]));

  void _startPetEntry() {
    int count = int.tryParse(_petCountController.text) ?? 0;
    if (count > 0) _showPetEntryForm(1, count, []);
  }

  void _showPetEntryForm(int current, int total, List<Map<String, dynamic>> petList) {
    final nameC = TextEditingController();
    String? base64Image;

    showDialog(context: context, barrierDismissible: false, builder: (context) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
      title: Text("Pet #$current Details"),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        GestureDetector(
          onTap: () async {
            final ImagePicker picker = ImagePicker();
            final XFile? image = await picker.pickImage(source: ImageSource.gallery);
            if (image != null) {
              final bytes = await image.readAsBytes();
              setDialogState(() => base64Image = base64Encode(bytes));
            }
          },
          child: CircleAvatar(radius: 40, backgroundImage: base64Image != null ? MemoryImage(base64Decode(base64Image!)) : null, child: base64Image == null ? const Icon(Icons.add_a_photo) : null),
        ),
        const SizedBox(height: 10),
        TextField(controller: nameC, decoration: const InputDecoration(hintText: "Pet Name")),
      ]),
      actions: [ElevatedButton(onPressed: () {
        petList.add({"name": nameC.text, "schedule": [], "breed": "Unknown", "weight": "0", "image": base64Image});
        Navigator.pop(context);
        if (current < total) _showPetEntryForm(current + 1, total, petList); else _finalSave(petList);
      }, child: const Text("Next"))],
    )));
  }

  Widget _inputBox(String hint, TextEditingController c, {bool isNumber = false}) => TextField(controller: c, keyboardType: isNumber ? TextInputType.number : TextInputType.text, decoration: InputDecoration(filled: true, fillColor: Colors.white, hintText: hint, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))));
}

// --- PART 2: DASHBOARD ---
class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  List<dynamic> pets = [];
  @override
  void initState() { super.initState(); _load(); }
  void _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() { pets = jsonDecode(prefs.getString('pets_data') ?? "[]"); });
  }
  void _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const MyHomePage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("PawMate Dashboard"), backgroundColor: Colors.deepPurple.shade50, actions: [PopupMenuButton<String>(onSelected: (val) { if (val == 'logout') _logout(); }, itemBuilder: (context) => [const PopupMenuItem(value: 'logout', child: Text("Logout & Reset"))])]),
      body: pets.isEmpty ? const Center(child: Text("No pets registered.")) : ListView.builder(
        itemCount: pets.length,
        itemBuilder: (context, i) => Card(
          margin: const EdgeInsets.all(10),
          child: ListTile(
            leading: CircleAvatar(backgroundImage: pets[i]['image'] != null ? MemoryImage(base64Decode(pets[i]['image'])) : null, child: pets[i]['image'] == null ? const Icon(Icons.pets) : null),
            title: Text(pets[i]['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text("Breed: ${pets[i]['breed']}"),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => PetDetailHub(pet: pets[i], onUpdate: (val) {
              setState(() { pets[i] = val; });
              SharedPreferences.getInstance().then((p) => p.setString('pets_data', jsonEncode(pets)));
            }, onDelete: () {
              setState(() { pets.removeAt(i); });
              SharedPreferences.getInstance().then((p) => p.setString('pets_data', jsonEncode(pets)));
              Navigator.pop(context);
            }))),
          ),
        ),
      ),
    );
  }
}

// --- PART 3: SMART HUB ---
class PetDetailHub extends StatefulWidget {
  final Map<String, dynamic> pet;
  final Function(Map<String, dynamic>) onUpdate;
  final VoidCallback onDelete;
  const PetDetailHub({super.key, required this.pet, required this.onUpdate, required this.onDelete});
  @override
  State<PetDetailHub> createState() => _PetDetailHubState();
}

class _PetDetailHubState extends State<PetDetailHub> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Map<String, dynamic> currentPet;
  double bowlWeight = 0.0;
  bool isNear = false;
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    currentPet = widget.pet;
    _dbRef.child('food_weight').onValue.listen((event) { if (mounted) setState(() { bowlWeight = double.tryParse(event.snapshot.value.toString()) ?? 0.0; }); });
    _dbRef.child('pet_is_near').onValue.listen((event) {
      if (mounted) {
        bool detected = event.snapshot.value == true;
        if (detected && !isNear) NotificationService.showProximityAlert(currentPet['name']);
        setState(() { isNear = detected; });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(currentPet['name']), actions: [PopupMenuButton<String>(onSelected: (val) { if (val == 'delete') widget.onDelete(); }, itemBuilder: (context) => [const PopupMenuItem(value: 'delete', child: Text("Delete Pet Profile", style: TextStyle(color: Colors.red)))])], bottom: TabBar(controller: _tabController, tabs: const [Tab(text: "Live Status"), Tab(text: "Schedule"), Tab(text: "Health")])),
      body: TabBarView(controller: _tabController, children: [_buildStatusTab(), _buildScheduleTab(), _buildHealthTab()]),
    );
  }

  Widget _buildStatusTab() {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [_statusCard("Bowl Weight", "${bowlWeight}g", bowlWeight < 30 ? Colors.orange : Colors.green), _statusCard("Pet Status", isNear ? "AT BOWL" : "AWAY", isNear ? Colors.red : Colors.blue)]),
      const SizedBox(height: 40),
      ElevatedButton.icon(icon: const Icon(Icons.restaurant, size: 30), label: const Text("DISPENSE FOOD NOW"), style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(20), backgroundColor: Colors.deepPurple, foregroundColor: Colors.white), onPressed: () => _dbRef.child('dispense_now').set(true)),
    ]);
  }

  Widget _statusCard(String t, String v, Color c) => Card(elevation: 4, child: Padding(padding: const EdgeInsets.all(25), child: Column(children: [Text(t), const SizedBox(height: 10), Text(v, style: TextStyle(color: c, fontSize: 20, fontWeight: FontWeight.bold))])));

  Widget _buildScheduleTab() {
    return Scaffold(
      floatingActionButton: FloatingActionButton(onPressed: _showScheduleDialog, child: const Icon(Icons.add)),
      body: ListView.builder(itemCount: currentPet['schedule'].length, itemBuilder: (context, i) {
        var s = currentPet['schedule'][i];
        DateTime dt = DateTime.parse(s['time']);
        return ListTile(leading: const Icon(Icons.alarm), title: Text("${s['type']} at ${TimeOfDay.fromDateTime(dt).format(context)}"));
      }),
    );
  }

  void _showScheduleDialog() async {
    String type = "Food"; DateTime date = DateTime.now(); TimeOfDay time = TimeOfDay.now();
    showDialog(context: context, builder: (c) => StatefulBuilder(builder: (c, setS) => AlertDialog(
      title: const Text("Schedule Task"),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButton<String>(value: type, items: ["Food", "Walk"].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setS(() => type = v!)),
        TextButton(onPressed: () async { var d = await showDatePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 30))); if(d != null) setS(() => date = d); }, child: Text("Date: ${date.day}/${date.month}")),
        TextButton(onPressed: () async { var t = await showTimePicker(context: context, initialTime: time); if(t != null) setS(() => time = t); }, child: Text("Time: ${time.format(context)}")),
      ]),
      actions: [ElevatedButton(onPressed: () {
        final dt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
        int nid = DateTime.now().millisecondsSinceEpoch.remainder(10000);
        setState(() { currentPet['schedule'].add({"type": type, "time": dt.toIso8601String(), "id": nid}); });
        NotificationService.schedulePetTask(nid, currentPet['name'], type, dt);
        widget.onUpdate(currentPet);
        Navigator.pop(context);
      }, child: const Text("Set Alarm"))],
    )));
  }

  Widget _buildHealthTab() {
    return Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      GestureDetector(
        onTap: () async {
          final ImagePicker picker = ImagePicker();
          final XFile? image = await picker.pickImage(source: ImageSource.gallery);
          if (image != null) {
            final bytes = await image.readAsBytes();
            setState(() { currentPet['image'] = base64Encode(bytes); });
            widget.onUpdate(currentPet);
          }
        },
        child: CircleAvatar(radius: 50, backgroundImage: currentPet['image'] != null ? MemoryImage(base64Decode(currentPet['image'])) : null, child: currentPet['image'] == null ? const Icon(Icons.camera_alt, size: 40) : null),
      ),
      const SizedBox(height: 10),
      const Text("Tap to change photo", style: TextStyle(fontSize: 12, color: Colors.grey)),
      const Divider(height: 40),
      ListTile(title: const Text("Breed"), subtitle: Text(currentPet['breed'] ?? "Unknown"), trailing: const Icon(Icons.edit)),
      ListTile(title: const Text("Weight (kg)"), subtitle: Text("${currentPet['weight']} kg"), trailing: const Icon(Icons.edit)),
    ]));
  }
}