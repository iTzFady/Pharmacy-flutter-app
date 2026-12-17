import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pharmacy/constants/app_constants.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/viewmodels/login_view_model.dart';
import 'package:pharmacy/widgets/app_background.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final LoginViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = LoginViewModel();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final error = await _vm.login(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted || error == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.75),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white),
                    ),
                    child: SvgPicture.asset(AppConstants.logoSvg, height: 84),
                  ),
                  const SizedBox(height: 20),
                  const Text('صيدلية', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: AppColors.text, height: 1.1)),
                  const SizedBox(height: 6),
                  const Text('إدارة المخزون وصرف الأدوية بسهولة', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: AppColors.textMuted)),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 24, offset: const Offset(0, 8))],
                    ),
                    child: Form(
                      key: _formKey,
                      child: ListenableBuilder(
                        listenable: _vm,
                        builder: (context, _) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text('تسجيل الدخول', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text)),
                              const SizedBox(height: 18),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.email],
                                decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.alternate_email_rounded)),
                                validator: (value) {
                                  final email = value?.trim() ?? '';
                                  if (email.isEmpty) return 'أدخل البريد الإلكتروني';
                                  if (!email.contains('@')) return 'البريد الإلكتروني غير صالح';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _vm.obscurePassword,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _vm.isLoading ? null : _login(),
                                autofillHints: const [AutofillHints.password],
                                decoration: InputDecoration(
                                  labelText: 'كلمة المرور',
                                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    onPressed: _vm.togglePasswordVisibility,
                                    icon: Icon(_vm.obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                                    tooltip: _vm.obscurePassword ? 'إظهار' : 'إخفاء',
                                  ),
                                ),
                                validator: (value) {
                                  if ((value ?? '').isEmpty) return 'أدخل كلمة المرور';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton(
                                onPressed: _vm.isLoading ? null : _login,
                                child: _vm.isLoading
                                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                                    : const Text('دخول'),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
