import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Sign In: No changes needed here usually
  Future<AuthResponse> signIn(String email, String password) {
    return _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // Sign Up: UPDATED to accept and store 'name'
  Future<AuthResponse> signUp(String email, String password, String name) {
    return _supabase.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': name,
      },
    );
  }

  Future<void> signOut() {
    return _supabase.auth.signOut();
  }

  // Helper to get the current user's email
  String? get currentUserEmail {
    return _supabase.auth.currentUser?.email;
  }
  String? get currentUserName {
    final metadata = _supabase.auth.currentUser?.userMetadata;
    return metadata?['full_name'];
  }
  
  // Helper to get current User ID (useful for database inserts)
  String? get currentUserId {
    return _supabase.auth.currentUser?.id;
  }
}