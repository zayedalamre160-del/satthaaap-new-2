import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';
import '../../core/enums/enums.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/legal_pages.dart';
import 'auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _isLogin = true; // Toggle between Login and Register
  bool _acceptedTerms = false; // terms checkbox state
  UserRole _selectedRole = UserRole.customer;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    if (!_isLogin && !_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الرجاء الموافقة على شروط الاستخدام وسياسة الخصوصية'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final controller = ref.read(authControllerProvider.notifier);

    if (_isLogin) {
      controller.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } else {
      controller.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        role: _selectedRole,
        fullName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
      );
    }
  }

  /// Test login - tries sign in first, creates account if needed
  Future<void> _testLogin(
    WidgetRef ref, {
    required String email,
    required String password,
    required UserRole role,
    required String name,
  }) async {
    final controller = ref.read(authControllerProvider.notifier);

    // Step 1: Try to sign in first (fastest path for existing users)
    await controller.signIn(email: email, password: password);

    // Wait for operation
    await Future.delayed(const Duration(milliseconds: 500));

    // Check result
    var state = ref.read(authControllerProvider);
    if (state.isAuthenticated) {
      return; // Success!
    }

    // Step 2: If sign in failed, check if it's "invalid credentials"
    // This could mean user doesn't exist OR wrong password
    // Try to create account
    if (state.error != null) {
      debugPrint('SignIn failed, trying SignUp: ${state.error}');

      await controller.signUp(
        email: email,
        password: password,
        role: role,
        fullName: name,
        phone: '0500000000',
      );

      // Wait for operation
      await Future.delayed(const Duration(milliseconds: 500));

      state = ref.read(authControllerProvider);
      if (state.isAuthenticated) {
        return; // Success!
      }

      // Step 3: If signup failed with "user_already_exists",
      // it means user exists but profile was deleted
      // We need to sign in and recreate profile
      if (state.error != null && state.error!.contains('already')) {
        debugPrint('User exists but profile missing, trying sign in again');
        await controller.signIn(email: email, password: password);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    // Show error if any
    ref.listen(authControllerProvider, (prev, next) {
      if (next.error != null && next.error != prev?.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error!), backgroundColor: Colors.red),
        );
      }
    });

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16),

                // Logo / Title
                Center(
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryBlue.withValues(alpha: 0.15),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'ديسكافري',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Cairo',
                    color: AppTheme.primaryBlue,
                    letterSpacing: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _isLogin ? 'تسجيل الدخول' : 'إنشاء حساب جديد',
                  style: Theme.of(context).textTheme.titleSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),

                // Role Selector (Only for Register)
                if (!_isLogin) ...[
                  Row(
                    children: [
                      Expanded(
                        child: _RoleButton(
                          label: 'عميل',
                          icon: Icons.person,
                          isSelected: _selectedRole == UserRole.customer,
                          onTap: () =>
                              setState(() => _selectedRole = UserRole.customer),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _RoleButton(
                          label: 'سائق',
                          icon: Icons.local_shipping,
                          isSelected: _selectedRole == UserRole.driver,
                          onTap: () =>
                              setState(() => _selectedRole = UserRole.driver),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],

                // Name Field (Only for Register)
                if (!_isLogin)
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'الاسم الكامل',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                  ),
                if (!_isLogin) const SizedBox(height: 16),

                // Email Field
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'البريد الإلكتروني',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 16),

                // Password Field
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'كلمة المرور',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (v) => v!.length < 6 ? '6 أحرف على الأقل' : null,
                ),

                // نسيت كلمة المرور
                if (_isLogin)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => _showForgotPasswordDialog(context),
                      child: const Text(
                        'نسيت كلمة المرور؟',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),

                // Phone Field (Only for Register)
                if (!_isLogin)
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم الجوال',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                const SizedBox(height: 16),

                // Terms of Service Checkbox (Only for Register)
                if (!_isLogin)
                  Row(
                    children: [
                      Checkbox(
                        value: _acceptedTerms,
                        onChanged: (val) {
                          setState(() {
                            _acceptedTerms = val ?? false;
                          });
                        },
                      ),
                      Expanded(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'أوافق على ',
                              style: TextStyle(fontSize: 13),
                            ),
                            GestureDetector(
                              onTap: () => openTermsOfService(context),
                              child: const Text(
                                'شروط الاستخدام',
                                style: TextStyle(
                                  color: Colors.blue,
                                  fontSize: 13,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                            const Text(' و ', style: TextStyle(fontSize: 13)),
                            GestureDetector(
                              onTap: () => openPrivacyPolicy(context),
                              child: const Text(
                                'سياسة الخصوصية',
                                style: TextStyle(
                                  color: Colors.blue,
                                  fontSize: 13,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                if (!_isLogin) const SizedBox(height: 16),

                // Submit Button
                ElevatedButton(
                  onPressed: authState.isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: authState.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isLogin ? 'دخول' : 'إنشاء حساب'),
                ),
                const SizedBox(height: 16),

                // Toggle Login/Register
                TextButton(
                  onPressed: () => setState(() => _isLogin = !_isLogin),
                  child: Text(
                    _isLogin
                        ? 'ليس لديك حساب؟ سجل الآن'
                        : 'لديك حساب؟ سجل دخولك',
                  ),
                ),

                if (AppConstants.canShowDemoLogins) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    '🧪 تسجيل دخول تجريبي',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'سيتم إنشاء الحساب تلقائياً إذا لم يكن موجوداً',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 10),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: authState.isLoading
                              ? null
                              : () => _testLogin(
                                  ref,
                                  email: AppConstants.demoCustomerEmail,
                                  password: AppConstants.demoLoginPassword,
                                  role: UserRole.customer,
                                  name: 'عميل تجريبي',
                                ),
                          icon: const Icon(Icons.person),
                          label: const Text('دخول كعميل'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: authState.isLoading
                              ? null
                              : () => _testLogin(
                                  ref,
                                  email: AppConstants.demoDriverEmail,
                                  password: AppConstants.demoLoginPassword,
                                  role: UserRole.driver,
                                  name: 'سائق تجريبي',
                                ),
                          icon: const Icon(Icons.local_shipping),
                          label: const Text('دخول كسائق'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 24),

                // روابط قانونية
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => openPrivacyPolicy(context),
                      child: const Text(
                        'سياسة الخصوصية',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                    const Text('•', style: TextStyle(color: Colors.grey)),
                    TextButton(
                      onPressed: () => openTermsOfService(context),
                      child: const Text(
                        'شروط الاستخدام',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// نسيت كلمة المرور
  void _showForgotPasswordDialog(BuildContext context) {
    final resetEmailController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استعادة كلمة المرور'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'أدخل بريدك الإلكتروني وسنرسل لك رابط إعادة تعيين كلمة المرور',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: resetEmailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'البريد الإلكتروني',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = resetEmailController.text.trim();
              if (email.isEmpty) return;
              try {
                await Supabase.instance.client.auth.resetPasswordForEmail(
                  email,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم إرسال رابط إعادة التعيين إلى بريدك'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('خطأ: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('إرسال'),
          ),
        ],
      ),
    );
  }
}

class _RoleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryBlue : AppTheme.cardBg,
          borderRadius: AppTheme.radiusMedium,
          border: Border.all(
            color: isSelected ? AppTheme.primaryBlue : AppTheme.cardBorder,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : AppTheme.textMuted,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textMuted,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
