import 'admin/admin_dashboard.dart';
import 'caretaker/caretaker_dashboard.dart';
import 'parent/parent_dashboard.dart';

import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'user_model.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final AuthService _authService = AuthService();

  final TextEditingController _emailController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  UserRole _selectedRole = UserRole.caretaker;

  bool _obscurePassword = true;
  bool _isLoading = false;

  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ==========================================================
  // LOGIN
  // ==========================================================

  Future<void> _login() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _errorMessage = null;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your email address.';
      });
      return;
    }

    if (password.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your password.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final profile = await _authService.login(
        email: email,
        password: password,
        selectedRole: _roleString(_selectedRole),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
      });

      if (profile == null) {
        setState(() {
          _errorMessage = 'Unable to load user profile.';
        });
        return;
      }

      // --------------------------------------------------------
      // For now we return the profile to the parent.
      //
      // The next step will connect this to:
      // AdminDashboard
      // CaretakerDashboard
      // ParentDashboard
      // --------------------------------------------------------

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RoleRouter(
            profile: profile,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst(
          'Exception: ',
          '',
        );
      });
    }
  }

  // ==========================================================
  // ROLE STRING
  // ==========================================================

  String _roleString(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return 'admin';

      case UserRole.caretaker:
        return 'caretaker';

      case UserRole.parent:
        return 'parent';
    }
  }

  // ==========================================================
  // FORGOT PASSWORD
  // ==========================================================

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      setState(() {
        _errorMessage =
            'Enter your email first to reset your password.';
      });
      return;
    }

    try {
      await _authService.resetPassword(email);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password reset email sent.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = e.toString().replaceFirst(
          'Exception: ',
          '',
        );
      });
    }
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 1050,
              ),
              child: Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: LayoutBuilder(
                    builder: (
                      context,
                      constraints,
                    ) {
                      final isWide =
                          constraints.maxWidth >= 750;

                      if (isWide) {
                        return Row(
                          children: [
                            Expanded(
                              child: _buildWelcomePanel(),
                            ),
                            const SizedBox(width: 40),
                            Expanded(
                              child: _buildLoginForm(),
                            ),
                          ],
                        );
                      }

                      return Column(
                        children: [
                          _buildSmallLogo(),
                          const SizedBox(height: 25),
                          _buildLoginForm(),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // WELCOME PANEL
  // ==========================================================

  Widget _buildWelcomePanel() {
    return Container(
      padding: const EdgeInsets.all(30),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _buildSmallLogo(),

          const SizedBox(height: 35),

          const Icon(
            Icons.psychology_alt_outlined,
            size: 90,
          ),

          const SizedBox(height: 25),

          const Text(
            'Assistive Learning Tool',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          const Text(
            'Monitor learning, track performance, '
            'and support children through '
            'interactive learning games.',
            style: TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Colors.black54,
            ),
          ),

          const SizedBox(height: 30),

          _featureRow(
            Icons.bluetooth,
            'Connected learning devices',
          ),

          _featureRow(
            Icons.analytics_outlined,
            'Detailed performance analytics',
          ),

          _featureRow(
            Icons.trending_up,
            'Learning progress tracking',
          ),

          _featureRow(
            Icons.people_outline,
            'Child and caretaker management',
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // SMALL LOGO
  // ==========================================================

  Widget _buildSmallLogo() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: const Color(0xFF3F6FF5),
          ),
          child: const Icon(
            Icons.menu_book,
            color: Colors.white,
            size: 27,
          ),
        ),

        const SizedBox(width: 12),

        const Text(
          'ATL',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // FEATURE ROW
  // ==========================================================

  Widget _featureRow(
    IconData icon,
    String text,
  ) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 16,
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 22,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // LOGIN FORM
  // ==========================================================

  Widget _buildLoginForm() {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'Welcome Back',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Sign in to continue to ATL.',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 15,
            ),
          ),

          const SizedBox(height: 30),

          const Text(
            'Email',
            style: TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: _emailController,
            keyboardType:
                TextInputType.emailAddress,
            decoration: InputDecoration(
              hintText: 'Enter your email',
              prefixIcon: const Icon(
                Icons.email_outlined,
              ),
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(12),
              ),
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Password',
            style: TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            onSubmitted: (_) => _login(),
            decoration: InputDecoration(
              hintText: 'Enter your password',
              prefixIcon: const Icon(
                Icons.lock_outline,
              ),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    _obscurePassword =
                        !_obscurePassword;
                  });
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons
                          .visibility_off_outlined,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(12),
              ),
            ),
          ),

          const SizedBox(height: 22),

          const Text(
            'I am a',
            style: TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 10),

          Column(
            children: [
                Row(
                children: [
                    Expanded(
                    child: _roleButton(
                        UserRole.caretaker,
                        Icons.medical_services_outlined,
                        'Caretaker',
                    ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                    child: _roleButton(
                        UserRole.parent,
                        Icons.family_restroom,
                        'Parent',
                    ),
                    ),
                ],
                ),

                const SizedBox(height: 12),

                SizedBox(
                width: double.infinity,
                child: _roleButton(
                    UserRole.admin,
                    Icons.admin_panel_settings_outlined,
                    'Admin',
                ),
                ),
            ],
            ),

          const SizedBox(height: 20),

          if (_errorMessage != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(
                bottom: 18,
              ),
              decoration: BoxDecoration(
                borderRadius:
                    BorderRadius.circular(10),
                color: Colors.red.shade50,
              ),
              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline,
                    color: Colors.red.shade700,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        color: Colors.red.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed:
                  _isLoading ? null : _login,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    const Color(0xFF3F6FF5),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 23,
                      height: 23,
                      child:
                          CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'LOGIN',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),
            ),
          ),

          const SizedBox(height: 16),

          Center(
            child: TextButton(
              onPressed:
                  _isLoading
                      ? null
                      : _forgotPassword,
              child: const Text(
                'Forgot Password?',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // ROLE BUTTON
  // ==========================================================

  Widget _roleButton(
    UserRole role,
    IconData icon,
    String title,
  ) {
    final selected =
        _selectedRole == role;

    return InkWell(
      borderRadius:
          BorderRadius.circular(12),
      onTap: () {
        setState(() {
          _selectedRole = role;
          _errorMessage = null;
        });
      },
      child: Container(
        padding:
            const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 10,
        ),
        decoration: BoxDecoration(
          borderRadius:
              BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? const Color(0xFF3F6FF5)
                : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 21,
            ),

            const SizedBox(width: 8),

            Flexible(
              child: Text(
                title,
                overflow:
                    TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: selected
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// TEMPORARY ROLE LOADING PAGE
// ============================================================
//
// This is temporary.
// In the next step this will automatically open:
//
// Admin       -> Admin Dashboard
// Caretaker   -> Caretaker Dashboard
// Parent      -> Parent Dashboard
//
// ============================================================

class RoleRouter extends StatelessWidget {
  final Map<String, dynamic> profile;

  const RoleRouter({
    super.key,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    final role =
        profile['role']?.toString().toLowerCase();

    switch (role) {
      case 'admin':
        return AdminDashboard(
          profile: profile,
        );

      case 'caretaker':
        return CaretakerDashboard(
          profile: profile,
        );

      case 'parent':
        return ParentDashboard(
          profile: profile,
        );

      default:
        return Scaffold(
          body: Center(
            child: Text(
              'Unknown user role: $role',
              textAlign: TextAlign.center,
            ),
          ),
        );
    }
  }
}