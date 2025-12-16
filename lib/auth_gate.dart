import 'package:flutter/material.dart';
import 'package:notes/ui/auth/Login.dart';
import 'package:notes/ui/user/Home.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if(snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasData) {
          final authState = snapshot.data!;
          if (authState.session != null) {
            return const HomePage();
          } else {
            return const LoginPage();
          }
        } else {
          return const Placeholder();
        }
      },
    );
  }
}