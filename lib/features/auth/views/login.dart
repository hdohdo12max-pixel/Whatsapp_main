import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whatsapp_clone/features/auth/views/user_details.dart';
import 'package:whatsapp_clone/shared/models/user.dart';
import 'package:whatsapp_clone/shared/utils/snackbars.dart';
import 'package:whatsapp_clone/shared/widgets/buttons.dart';
import 'package:whatsapp_clone/theme/theme.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;

  Future<void> _signIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final phoneNum = _phoneController.text.trim().replaceAll(' ', '');

    if (email.isEmpty || password.isEmpty || phoneNum.isEmpty) {
      showSnackBar(context: context, content: 'يرجى إدخال البريد الإلكتروني وكلمة المرور ورقم الهاتف');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (!mounted) return;
      final phone = Phone(
        code: '+964',
        number: phoneNum,
        formattedNumber: '+964$phoneNum',
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => UserDetailsPage(phone: phone),
        ),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      showSnackBar(
        context: context,
        content: e.message ?? 'فشل تسجيل الدخول، تأكد من بيانات حساب العائلة',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorTheme = Theme.of(context).custom.colorTheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? colorTheme.backgroundColor
            : colorTheme.appBarColor,
        title: const Text('تسجيل دخول العائلة'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const Text(
                'أدخل البريد الإلكتروني وكلمة المرور الخاصة بك ورقم هاتفك للتعريف داخل العائلة',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني (Email)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور (Password)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'رقم الهاتف العراقي (بدون 0 بالبداية مثل 770...)',
                  prefixText: '+964 ',
                  border: OutlineInputBorder(),
                ),
              ),
              const Spacer(),
              _isLoading
                  ? const CircularProgressIndicator()
                  : GreenElevatedButton(
                      onPressed: _signIn,
                      text: 'دخول',
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
