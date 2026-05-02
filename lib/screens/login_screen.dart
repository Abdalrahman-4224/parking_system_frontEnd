import 'package:flutter/material.dart';
import 'package:flutter_login/flutter_login.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahdat_aliraq/data/providers/auth_provider.dart';
import '../data/services/api_service.dart';

import '../utils/location_service.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  Duration get loginTime => const Duration(milliseconds: 2250);
  String? _pendingUsername;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        LocationService.checkAndRequestLocationService(context);
      }
    });
  }

  String _formatPhone(String raw) {
    final digits = raw.trim();
    if (digits.startsWith('+')) return digits;
    if (digits.startsWith('00964')) return '+${digits.substring(2)}';
    if (digits.startsWith('0964')) return '+${digits.substring(1)}';
    if (digits.startsWith('964')) return '+$digits';
    // local Iraqi number — prepend +964
    return '+964$digits';
  }

  Future<String?> _authUser(LoginData data) async {
    try {
      final phone = _formatPhone(data.name);
      await ref.read(authProvider.notifier).login(phone, data.password);
      return null;
    } catch (e) {
      return e.toString().replaceAll("Exception: ", "");
    }
  }

  // Step 1 — send OTP only, do NOT register yet
  Future<String?> _signupUser(SignupData data) async {
    try {
      _pendingUsername = data.additionalSignupData?['username'] ?? '';
      await ApiService().sendOtp(_formatPhone(data.name ?? ''));
      return null;
    } catch (e) {
      return e.toString().replaceAll("Exception: ", "");
    }
  }

  // Step 2 — verify OTP, then register
  Future<String?> _confirmSignup(String code, LoginData data) async {
    final apiService = ApiService();
    final phone = _formatPhone(data.name);
    try {
      await apiService.verifyOtp(phone, code);
      final response = await apiService.signup(
        _pendingUsername ?? '',
        phone,
        data.password,
      );
      ref.read(authProvider.notifier).setToken(response.token);
      return null;
    } catch (e) {
      return e.toString().replaceAll("Exception: ", "");
    }
  }

  Future<String?> _recoverPassword(String name) async {
    return "هذه الميزة غير متوفرة حالياً";
  }

  @override
  Widget build(BuildContext context) {
    return FlutterLogin(
      title: 'اسهلي',
      onLogin: _authUser,
      onSignup: _signupUser,
      onConfirmSignup: _confirmSignup,
      onSubmitAnimationCompleted: () {
        context.go('/home');
      },
      onRecoverPassword: _recoverPassword,
      messages: LoginMessages(
        userHint: 'رقم الجوال',
        passwordHint: 'كلمة المرور',
        confirmPasswordHint: 'تأكيد كلمة المرور',
        loginButton: 'تسجيل الدخول',
        signupButton: 'إنشاء حساب',
        forgotPasswordButton: 'نسيت كلمة المرور؟',
        recoverPasswordButton: 'استعادة',
        recoverPasswordDescription:
            'أدخل بريدك الإلكتروني لاستعادة كلمة المرور',
        recoverPasswordIntro: 'استعادة كلمة المرور',
        goBackButton: 'رجوع',
        confirmPasswordError: 'كلمة المرور غير متطابقة',
        additionalSignUpFormDescription:
            'يرجى إكمال البيانات التالية لإكمال التسجيل',
        additionalSignUpSubmitButton: 'إرسال رمز التحقق',
        confirmSignupIntro: 'تم إرسال رمز التحقق عبر واتساب',
        confirmSignupButton: 'تأكيد وإنشاء الحساب',
        confirmSignupSuccess: 'تم التحقق بنجاح!',
        resendCodeButton: 'إعادة إرسال الرمز',
      ),
      theme: LoginTheme(
        primaryColor: const Color(0xFF5B4DFF),
        accentColor: Colors.white,
        errorColor: Colors.redAccent,
        titleStyle: GoogleFonts.cairo(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
        bodyStyle: GoogleFonts.cairo(),
        textFieldStyle: GoogleFonts.cairo(),
        buttonStyle: GoogleFonts.cairo(fontWeight: FontWeight.w800),
        cardTheme: CardTheme(
          color: Colors.white,
          elevation: 5,
          margin: const EdgeInsets.only(top: 30),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.0),
          ),
        ),
        inputTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey[50],
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 16,
          ),
          errorStyle: GoogleFonts.cairo(color: Colors.redAccent),
          labelStyle: GoogleFonts.cairo(),
          hintStyle: GoogleFonts.cairo(),
          enabledBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.grey[200]!, width: 4),
            borderRadius: BorderRadius.circular(16),
          ),
          focusedBorder: UnderlineInputBorder(
            borderSide: const BorderSide(color: Color(0xFF5B4DFF), width: 5),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        buttonTheme: LoginButtonTheme(
          splashColor: Colors.purple,
          backgroundColor: const Color(0xFF5B4DFF),
          highlightColor: Colors.lightBlue,
          elevation: 9.0,
          highlightElevation: 6.0,
          shape: BeveledRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      userValidator: (value) {
        if (value!.isEmpty) {
          return 'الرجاء إدخال رقم الجوال';
        }
        return null;
      },
      passwordValidator: (value) {
        if (value!.isEmpty) {
          return 'الرجاء إدخال كلمة المرور';
        }
        if (value.length < 6) {
          return 'كلمة المرور قصيرة جداً';
        }
        return null;
      },
      additionalSignupFields: [
        UserFormField(
          keyName: 'username',
          displayName: 'اسم المستخدم',
          icon: const Icon(Icons.person_outline),
        ),
      ],
    );
  }
}
