import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'water_dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Try to initialize Firebase; if it fails (no config), fall back to demo mode.
  bool firebaseAvailable = false;
  try {
    await Firebase.initializeApp();
    firebaseAvailable = true;
  } catch (e) {
    // Initialization may fail on devices without platform config. We'll run in demo mode.
    debugPrint('Firebase.initializeApp() failed — running in demo mode: $e');
    firebaseAvailable = false;
  }
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    home: WaterLoginScreen(firebaseEnabled: firebaseAvailable),
  ));
}

class WaterLoginScreen extends StatefulWidget {
  final bool firebaseEnabled;

  const WaterLoginScreen({super.key, this.firebaseEnabled = true});

  @override
  State<WaterLoginScreen> createState() => _WaterLoginScreenState();
}

class _WaterLoginScreenState extends State<WaterLoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String? errorMsg;

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() => errorMsg = "Please enter both email and password.");
      return;
    }

    try {
      // If Firebase isn't available, run a simple demo login flow (accept any credentials)
      if (!widget.firebaseEnabled) {
        // Demo user values
        final demoName = 'Demo User';
        final demoTarget = '2000';
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => WaterDashboard(
              userName: demoName,
              target: demoTarget,
            ),
          ),
        );
        return;
      }

      // Use Firebase Authentication for sign-in
      final credential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      final uid = credential.user?.uid;
      if (uid == null) {
        setState(() => errorMsg = "Authentication failed.");
        return;
      }

      // Fetch additional user metadata (name, target) from Firestore by uid
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final userData = doc.data();

      final userName = userData != null && userData['name'] != null
          ? userData['name'].toString()
          : credential.user?.email ?? 'User';
      final target = userData != null && userData['target'] != null
          ? userData['target'].toString()
          : '2000';

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => WaterDashboard(
            userName: userName,
            target: target,
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      // Map common Firebase auth errors to friendly messages
      String msg;
      if (e.code == 'user-not-found' || e.code == 'wrong-password') {
        msg = 'Invalid email or password.';
      } else if (e.code == 'invalid-email') {
        msg = 'The email address is badly formatted.';
      } else {
        msg = 'Authentication error: ${e.message}';
      }
      setState(() => errorMsg = msg);
    } catch (e) {
      setState(() => errorMsg = 'Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Water Intake Login'),
        centerTitle: true,
        backgroundColor: Colors.lightBlueAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.network(
              'https://cdn-icons-png.flaticon.com/512/2913/2913461.png',
              height: 130,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: "Email",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(
                labelText: "Password",
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _login,
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  minimumSize: const Size.fromHeight(45)),
              child: const Text("Login"),
            ),
            if (errorMsg != null) ...[
              const SizedBox(height: 10),
              Text(errorMsg!,
                  style: const TextStyle(color: Colors.red, fontSize: 16)),
            ]
          ],
        ),
      ),
    );
  }
}
