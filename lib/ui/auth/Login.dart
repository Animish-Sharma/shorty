import 'package:flutter/material.dart';
import 'package:notes/controllers/auth_service.dart';
import 'package:notes/ui/auth/Register.dart';
import 'package:notes/ui/user/Home.dart';
// import 'package:notes/ui/auth/Register.dart'; // Ensure this import exists in your project

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final bool _obscurePassword = true;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final authService = AuthService();

  // The specific pink color from the design
  final Color _brandColor = const Color(0xFFFF4F6F);
  final Color _textColor = const Color(0xFF2D2D2D);
  final Color _labelColor = const Color(0xFF8A8A8A);

  void signIn() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill in all fields")),
      );
      return;
    }
    try{
      await authService.signIn(email, password);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Sign In successful!")),
      );
      Navigator.of(context).push(MaterialPageRoute(builder: (context)=> const HomePage()));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Sign In failed")),
      );
    }
  } 

  @override
  Widget build(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    double height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: _brandColor, // Background is pink to cover the top status bar area
      body: SizedBox(
        height: height,
        width: width,
        child: Stack(
          children: [
            // 1. BACKGROUND HEADER (Logo Area)
            Positioned(
              top: height * 0.12,
              left: 0,
              right: 0,
              child: const Center(
                child: Text(
                  "Shorty",
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),

            // 2. WHITE FORM CARD (Bottom Sheet style)
            Positioned(
              bottom: 0,
              child: Container(
                height: height * 0.75, // Occupies bottom 75% of screen
                width: width,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 30),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Sign In",
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: _textColor,
                          ),
                        ),
                        const SizedBox(height: 40),

                        // EMAIL
                        _buildLabel("Email"),
                        _buildTextField(hint: "aapkamail@aapkimailprovider.com", icon: null, controller: _emailController),

                        const SizedBox(height: 30),

                        // PASSWORD
                        _buildLabel("Password"),
                        _buildPasswordField(controller: _passwordController),

                        const SizedBox(height: 15),

                        // FORGOT PASSWORD
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            "Forgot password?",
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                              fontWeight: FontWeight.w500
                            ),
                          ),
                        ),

                        const SizedBox(height: 40),

                        // LOGIN BUTTON
                        SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: signIn,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _brandColor,
                              foregroundColor: Colors.white,
                              elevation: 5,
                              shadowColor: _brandColor.withOpacity(0.4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              "Sign In",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // SIGN UP LINK
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Don't have an account? ",
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                context,
                                  MaterialPageRoute(builder: (context) => const RegisterPage()),
                                );
                              },
                              child: Text(
                                "Sign Up",
                                style: TextStyle(
                                    color: _brandColor,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 30),

                        // DIVIDER OR
                        Row(
                          children: [
                            Expanded(child: Divider(color: Colors.grey[300])),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Text("OR", style: TextStyle(color: Colors.grey[400])),
                            ),
                            Expanded(child: Divider(color: Colors.grey[300])),
                          ],
                        ),

                        const SizedBox(height: 30),

                        // SOCIAL ICONS
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildSocialIcon(Icons.facebook),
                            const SizedBox(width: 20),
                            _buildSocialIcon(Icons.g_mobiledata_rounded), // Using generic G icon
                            const SizedBox(width: 20),
                            _buildSocialIcon(Icons.alternate_email), // Placeholder for Twitter
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // HELPER: Label Text above field
  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        text,
        style: TextStyle(
          color: _textColor,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  // HELPER: Standard Text Field
  Widget _buildTextField({required String hint, IconData? icon, TextEditingController? controller}) {
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          isDense: true,
        ),
      ),
    );
  }

  // HELPER: Password Field
  Widget _buildPasswordField({TextEditingController? controller}) {
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                hintText: "Enter password",
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                isDense: true,
              ),
            ),
          ),
          // Note: The design doesn't explicitly show the eye icon, 
          // but it's good UX. You can remove this if you want exact 1:1 match.
          // IconButton(
          //   icon: Icon(
          //     _obscurePassword ? Icons.visibility_off : Icons.visibility,
          //     color: Colors.grey,
          //     size: 20,
          //   ),
          //   onPressed: () {
          //     setState(() => _obscurePassword = !_obscurePassword);
          //   },
          // )
        ],
      ),
    );
  }

  Widget _buildSocialIcon(IconData icon) {
    return GestureDetector(
      onTap: () {
        // This shows the pop-up (SnackBar)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Coming Soon"),
            duration: Duration(seconds: 3), // Disappears after 1 second
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      child: Container(
        height: 45,
        width: 45,
        decoration: BoxDecoration(
          color: const Color(0xFF3B3B58),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}