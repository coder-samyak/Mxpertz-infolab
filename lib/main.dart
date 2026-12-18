import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'data/home_content.dart';
import 'data/signup_repository.dart';
import 'data/store_repository.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UxeLoft',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(scaffoldBackgroundColor: Colors.white),
      home: const SplashToOnboardingScreen(),
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Image.asset(
          'assets/images/uxeloft_logo.png',
          key: const ValueKey('uxeloft-logo'),
          width: 150,
          height: 80,
          fit: BoxFit.contain,
          semanticLabel: 'UxeLoft logo',
        ),
      ),
    );
  }
}

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, this.onSkip, this.onNext});

  static const backgroundColor = Color(0xFF1A9EB7);
  static const titleColor = Color(0xFFFFAF00);
  static const controlColor = Color(0xFFFFAF00);
  static const descriptionColor = Color(0xFF8B8B8B);

  final VoidCallback? onSkip;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return _OnboardingPage(
      title: 'ONLINE PAYMENT',
      illustrationAsset: 'assets/images/onboarding_payment.jpg',
      illustrationLabel: 'Online payment illustration',
      illustrationKey: const ValueKey('onboarding-illustration'),
      onSkip: onSkip ?? () => _openShoppingOnboarding(context),
      onNext: onNext ?? () => _openShoppingOnboarding(context),
    );
  }
}

class OnboardingShoppingScreen extends StatelessWidget {
  const OnboardingShoppingScreen({super.key, this.onSkip, this.onNext});

  final VoidCallback? onSkip;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return _OnboardingPage(
      title: 'ONLINE SHOPPING',
      illustrationAsset: 'assets/images/onboarding_shopping_transparent.png',
      illustrationLabel: 'Online shopping illustration',
      illustrationKey: const ValueKey('shopping-onboarding-illustration'),
      illustrationWidthFactor: 0.76,
      onSkip: onSkip ?? () => _openDeliveryOnboarding(context),
      onNext: onNext ?? () => _openDeliveryOnboarding(context),
    );
  }
}

class OnboardingDeliveryScreen extends StatelessWidget {
  const OnboardingDeliveryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _OnboardingPage(
      title: 'HOME DELIVER SERVICE',
      illustrationAsset: 'assets/images/onboarding_delivery.jpg',
      illustrationLabel: 'Home delivery illustration',
      illustrationKey: const ValueKey('delivery-onboarding-illustration'),
      onSkip: () => _openLoginScreen(context),
      onNext: () => _openLoginScreen(context),
    );
  }
}

void _openShoppingOnboarding(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const OnboardingShoppingScreen()),
  );
}

void _openDeliveryOnboarding(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const OnboardingDeliveryScreen()),
  );
}

void _openLoginScreen(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
}

abstract interface class PhoneAuthService {
  Future<void> requestCode({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String message) onVerificationFailed,
    required VoidCallback onAutoVerified,
  });

  Future<void> verifyCode({
    required String verificationId,
    required String smsCode,
  });
}

class FirebasePhoneAuthService implements PhoneAuthService {
  FirebasePhoneAuthService({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  Future<void> requestCode({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String message) onVerificationFailed,
    required VoidCallback onAutoVerified,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (credential) async {
        try {
          await _auth.signInWithCredential(credential);
          onAutoVerified();
        } on FirebaseAuthException catch (error) {
          onVerificationFailed(_firebaseAuthErrorMessage(error));
        }
      },
      verificationFailed: (error) {
        onVerificationFailed(_firebaseAuthErrorMessage(error));
      },
      codeSent: (verificationId, _) => onCodeSent(verificationId),
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  @override
  Future<void> verifyCode({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      throw PhoneAuthFailure(_firebaseAuthErrorMessage(error));
    }
  }
}

class PhoneAuthFailure implements Exception {
  const PhoneAuthFailure(this.message);

  final String message;
}

abstract interface class GoogleAuthService {
  Future<void> signIn();
}

class FirebaseGoogleAuthService implements GoogleAuthService {
  FirebaseGoogleAuthService({FirebaseAuth? auth, GoogleSignIn? googleSignIn})
    : _auth = auth ?? FirebaseAuth.instance,
      _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;
  Future<void>? _initialization;

  @override
  Future<void> signIn() async {
    try {
      final initialization = _initialization ??= _googleSignIn.initialize();
      await initialization;

      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const GoogleAuthFailure(
          'Google did not return an ID token. Check the Firebase OAuth setup.',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await _auth.signInWithCredential(credential);
    } on GoogleSignInException catch (error) {
      final message = error.code == GoogleSignInExceptionCode.canceled
          ? 'Google sign-in was cancelled.'
          : error.description ?? 'Google sign-in failed. Check OAuth settings.';
      throw GoogleAuthFailure(message);
    }
  }
}

class GoogleAuthFailure implements Exception {
  const GoogleAuthFailure(this.message);

  final String message;
}

abstract interface class FacebookAuthService {
  Future<void> signIn();
}

class FirebaseFacebookAuthService implements FacebookAuthService {
  FirebaseFacebookAuthService({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  Future<void> signIn() async {
    try {
      final result = await FacebookAuth.instance.login(
        permissions: const ['email', 'public_profile'],
      );
      if (result.status == LoginStatus.cancelled) {
        throw const FacebookAuthFailure('Facebook sign-in was cancelled.');
      }
      if (result.status != LoginStatus.success || result.accessToken == null) {
        throw FacebookAuthFailure(
          result.message ?? 'Facebook sign-in could not be completed.',
        );
      }

      final credential = FacebookAuthProvider.credential(
        result.accessToken!.tokenString,
      );
      await _auth.signInWithCredential(credential);
    } on FirebaseAuthException {
      rethrow;
    } on FacebookAuthFailure {
      rethrow;
    } catch (error) {
      throw FacebookAuthFailure(error.toString());
    }
  }
}

class FacebookAuthFailure implements Exception {
  const FacebookAuthFailure(this.message);

  final String message;
}

String _firebaseAuthErrorMessage(FirebaseAuthException error) {
  switch (error.code) {
    case 'email-already-in-use':
      return 'An account already exists for that email address.';
    case 'invalid-email':
      return 'Enter a valid email address.';
    case 'weak-password':
      return 'Choose a stronger password.';
    case 'operation-not-allowed':
      return 'Enable this sign-in method in Firebase Authentication settings.';
    case 'invalid-phone-number':
      return 'That phone number is invalid. Check it and try again.';
    case 'invalid-verification-code':
      return 'That verification code is incorrect. Try again.';
    case 'session-expired':
      return 'That code has expired. Request a new one.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait and try again.';
    case 'quota-exceeded':
      return 'The SMS limit has been reached. Try again later.';
    default:
      return error.message ?? 'Phone sign-in failed. Please try again.';
  }
}

String _signupAuthErrorMessage(FirebaseAuthException error) {
  if (error.code == 'operation-not-allowed') {
    return 'Enable Email/Password in Firebase Console: Authentication → Sign-in method → Email/Password.';
  }
  return _firebaseAuthErrorMessage(error);
}

String _googleAuthErrorMessage(FirebaseAuthException error) {
  switch (error.code) {
    case 'account-exists-with-different-credential':
      return 'An account already exists with a different sign-in method.';
    case 'operation-not-allowed':
      return 'Enable Google sign-in in Firebase Authentication settings.';
    case 'network-request-failed':
      return 'Check your internet connection and try again.';
    case 'user-disabled':
      return 'This account has been disabled.';
    default:
      return error.message ?? 'Google sign-in failed. Please try again.';
  }
}

String _facebookAuthErrorMessage(FirebaseAuthException error) {
  switch (error.code) {
    case 'account-exists-with-different-credential':
      return 'An account already exists with a different sign-in method.';
    case 'operation-not-allowed':
      return 'Enable Facebook in Firebase Authentication and check the Meta app credentials.';
    case 'network-request-failed':
      return 'Check your internet connection and try again.';
    case 'user-disabled':
      return 'This account has been disabled.';
    default:
      return error.message ?? 'Facebook sign-in failed. Please try again.';
  }
}

String? _normalizeIndianPhoneNumber(String input) {
  final value = input.trim();
  final digits = value.replaceAll(RegExp(r'\D'), '');
  final phoneNumber = value.startsWith('+')
      ? '+$digits'
      : digits.startsWith('91') && digits.length == 12
      ? '+$digits'
      : '+91$digits';
  return RegExp(r'^\+91\d{10}$').hasMatch(phoneNumber) ? phoneNumber : null;
}

String? _normalizePhoneNumber(String input, String countryCode) {
  final value = input.trim();
  final digits = value.replaceAll(RegExp(r'\D'), '');
  if (value.startsWith('+')) {
    return digits.length >= 8 && digits.length <= 15 ? '+$digits' : null;
  }

  final callingCode = countryCode.replaceAll(RegExp(r'\D'), '');
  final nationalNumber =
      digits.startsWith(callingCode) && digits.length > callingCode.length
      ? digits.substring(callingCode.length)
      : digits;
  final internationalNumber = '$callingCode$nationalNumber';
  return internationalNumber.length >= 8 && internationalNumber.length <= 15
      ? '+$internationalNumber'
      : null;
}

class _PhoneCountry {
  const _PhoneCountry({
    required this.name,
    required this.flag,
    required this.callingCode,
  });

  final String name;
  final String flag;
  final String callingCode;
}

const _phoneCountries = [
  _PhoneCountry(name: 'Angola', flag: '🇦🇴', callingCode: '+244'),
  _PhoneCountry(name: 'India', flag: '🇮🇳', callingCode: '+91'),
];

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.authService,
    this.googleAuthService,
    this.facebookAuthService,
    this.homeContentSource,
  });

  final PhoneAuthService? authService;
  final GoogleAuthService? googleAuthService;
  final FacebookAuthService? facebookAuthService;
  final HomeContentSource? homeContentSource;

  static const accentColor = Color(0xFFFF7D00);
  static const buttonColor = Color(0xFF1A9EB7);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  late final PhoneAuthService _authService =
      widget.authService ?? FirebasePhoneAuthService();
  late final GoogleAuthService _googleAuthService =
      widget.googleAuthService ?? FirebaseGoogleAuthService();
  late final FacebookAuthService _facebookAuthService =
      widget.facebookAuthService ?? FirebaseFacebookAuthService();
  bool _isRequestingOtp = false;
  bool _isSigningInWithGoogle = false;
  bool _isSigningInWithFacebook = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    final enteredPhone = _phoneController.text.trim();
    if (enteredPhone.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter your phone number')));
      return;
    }

    final phoneNumber = _normalizeIndianPhoneNumber(enteredPhone);
    if (phoneNumber == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid 10-digit phone number for +91.'),
        ),
      );
      return;
    }

    setState(() => _isRequestingOtp = true);
    final verificationIdCompleter = Completer<String>();
    final navigator = Navigator.of(context);
    var otpRouteOpen = true;
    final otpRoute = navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => OtpVerificationScreen(
          verificationId: verificationIdCompleter.future,
          phoneNumber: phoneNumber,
          authService: _authService,
          homeContentSource: widget.homeContentSource,
        ),
      ),
    );
    unawaited(otpRoute.whenComplete(() => otpRouteOpen = false));

    void failOtpRequest(String message) {
      if (!verificationIdCompleter.isCompleted) {
        verificationIdCompleter.completeError(PhoneAuthFailure(message));
      }
      if (!mounted) return;
      setState(() => _isRequestingOtp = false);
      if (otpRouteOpen) navigator.pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }

    try {
      await _authService.requestCode(
        phoneNumber: phoneNumber,
        onCodeSent: (verificationId) {
          if (!mounted) return;
          setState(() => _isRequestingOtp = false);
          if (!verificationIdCompleter.isCompleted) {
            verificationIdCompleter.complete(verificationId);
          }
        },
        onVerificationFailed: failOtpRequest,
        onAutoVerified: _openHome,
      );
    } on FirebaseAuthException catch (error) {
      failOtpRequest(_firebaseAuthErrorMessage(error));
    } catch (error) {
      failOtpRequest('Could not send the verification code: $error');
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isSigningInWithGoogle = true);
    try {
      await _googleAuthService.signIn();
      _openHome();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_googleAuthErrorMessage(error))));
    } on GoogleAuthFailure catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isSigningInWithGoogle = false);
    }
  }

  Future<void> _signInWithFacebook() async {
    setState(() => _isSigningInWithFacebook = true);
    try {
      await _facebookAuthService.signIn();
      _openHome();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_facebookAuthErrorMessage(error))));
    } on FacebookAuthFailure catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isSigningInWithFacebook = false);
    }
  }

  void _openHome() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => HomeScreen(contentSource: widget.homeContentSource),
      ),
      (_) => false,
    );
  }

  void _openSignUp() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SignUpScreen(homeContentSource: widget.homeContentSource),
      ),
    );
  }

  void _closeLogin() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const OnboardingScreen()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            Positioned(
              top: -100,
              left: -100,
              child: _LoginGlow(color: LoginScreen.accentColor),
            ),
            Positioned(
              right: -100,
              bottom: -100,
              child: _LoginGlow(color: LoginScreen.accentColor),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
                  final fullHeight = constraints.maxHeight + keyboardInset;
                  final height = keyboardInset > 0
                      ? fullHeight - 36
                      : fullHeight;

                  return SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: SizedBox(
                      height: height,
                      child: Stack(
                        children: [
                          Positioned(
                            top: height * 0.085,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Image.asset(
                                'assets/images/uxeloft_logo.png',
                                key: const ValueKey('login-logo'),
                                width: 160,
                                height: 80,
                                fit: BoxFit.contain,
                                semanticLabel: 'UxeLoft logo',
                              ),
                            ),
                          ),
                          Positioned(
                            top: height * 0.26,
                            left: 0,
                            right: 0,
                            child: const Text(
                              'Welcome Back!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Positioned(
                            top: height * 0.32,
                            left: 0,
                            right: 0,
                            child: const Text(
                              'Login to continue',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          Positioned(
                            top: height * 0.394,
                            left: 30,
                            right: 30,
                            height: 48,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(
                                  color: const Color(0xFFF2F2F2),
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  const SizedBox(width: 14),
                                  const Icon(
                                    Icons.phone_iphone_outlined,
                                    color: Color(0xFFCCCCCC),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      key: const ValueKey('login-phone-number'),
                                      controller: _phoneController,
                                      keyboardType: TextInputType.phone,
                                      decoration: const InputDecoration(
                                        hintText: 'Phone Number',
                                        hintStyle: TextStyle(
                                          color: Color(0xFFBDBDBD),
                                          fontSize: 14,
                                        ),
                                        border: InputBorder.none,
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: height * 0.394 + 48 + height * 0.035,
                            left: 30,
                            right: 30,
                            height: 60,
                            child: Material(
                              key: const ValueKey('login-get-otp'),
                              color: LoginScreen.buttonColor,
                              borderRadius: BorderRadius.circular(32),
                              child: InkWell(
                                onTap: _isRequestingOtp ? null : _requestOtp,
                                borderRadius: BorderRadius.circular(32),
                                child: Center(
                                  child: _isRequestingOtp
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text(
                                          'GET OTP',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: height * 0.704,
                            left: 0,
                            right: 0,
                            child: const Text(
                              'Or Continue With',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Positioned(
                            top: height * 0.77,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: SizedBox(
                                width: 232,
                                height: 73,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      'assets/images/login_social_buttons.jpg',
                                      key: const ValueKey(
                                        'login-social-buttons',
                                      ),
                                      fit: BoxFit.contain,
                                      semanticLabel:
                                          'Continue with Google or Facebook',
                                    ),
                                    Positioned(
                                      left: 0,
                                      top: 0,
                                      bottom: 0,
                                      width: 108,
                                      child: Semantics(
                                        button: true,
                                        label: 'Continue with Google',
                                        child: Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            key: const ValueKey(
                                              'login-google-sign-in',
                                            ),
                                            onTap: _isSigningInWithGoogle
                                                ? null
                                                : _signInWithGoogle,
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            child: Center(
                                              child: _isSigningInWithGoogle
                                                  ? const SizedBox(
                                                      width: 22,
                                                      height: 22,
                                                      child:
                                                          CircularProgressIndicator(
                                                            color: LoginScreen
                                                                .buttonColor,
                                                            strokeWidth: 2,
                                                          ),
                                                    )
                                                  : const SizedBox.expand(),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      right: 0,
                                      top: 0,
                                      bottom: 0,
                                      width: 108,
                                      child: Semantics(
                                        button: true,
                                        label: 'Continue with Facebook',
                                        child: Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            key: const ValueKey(
                                              'login-facebook-sign-in',
                                            ),
                                            onTap: _isSigningInWithFacebook
                                                ? null
                                                : _signInWithFacebook,
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            child: Center(
                                              child: _isSigningInWithFacebook
                                                  ? const SizedBox(
                                                      width: 22,
                                                      height: 22,
                                                      child:
                                                          CircularProgressIndicator(
                                                            color: LoginScreen
                                                                .buttonColor,
                                                            strokeWidth: 2,
                                                          ),
                                                    )
                                                  : const SizedBox.expand(),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 8,
                            child: Center(
                              child: GestureDetector(
                                key: const ValueKey('login-sign-up'),
                                onTap: _openSignUp,
                                child: RichText(
                                  text: TextSpan(
                                    style: TextStyle(
                                      color: Color(0xFF888888),
                                      fontFamily: 'Roboto',
                                      fontSize: 13,
                                    ),
                                    children: [
                                      TextSpan(text: "Don't have an account? "),
                                      TextSpan(
                                        text: 'SIGN UP',
                                        style: TextStyle(
                                          color: LoginScreen.buttonColor,
                                          fontWeight: FontWeight.w700,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 18,
                            right: 4,
                            child: IconButton(
                              key: const ValueKey('login-close'),
                              onPressed: _closeLogin,
                              icon: const Icon(
                                Icons.close,
                                color: Colors.black,
                                size: 24,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({
    super.key,
    this.signupRepository,
    this.homeContentSource,
  });

  final SignupRepository? signupRepository;
  final HomeContentSource? homeContentSource;

  static const headingColor = Color(0xFF000000);
  static const fieldBorderColor = Color(0xFFF2F2F2);
  static const hintColor = Color(0xFFBDBDBD);

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _repeatPasswordController = TextEditingController();
  final _phoneController = TextEditingController();
  var _passwordVisible = false;
  var _repeatPasswordVisible = false;
  bool _isSubmitting = false;
  bool _isSigningInWithGoogle = false;
  bool _isSigningInWithFacebook = false;
  _PhoneCountry _selectedCountry = _phoneCountries.first;
  late final SignupRepository _signupRepository =
      widget.signupRepository ?? FirebaseSignupRepository();
  late final GoogleAuthService _googleAuthService = FirebaseGoogleAuthService();
  late final FacebookAuthService _facebookAuthService =
      FirebaseFacebookAuthService();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _repeatPasswordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if ([
      _emailController,
      _passwordController,
      _repeatPasswordController,
      _phoneController,
    ].any((controller) => controller.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all fields')),
      );
      return;
    }

    if (_passwordController.text != _repeatPasswordController.text) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Passwords do not match')));
      return;
    }

    final phoneNumber = _normalizePhoneNumber(
      _phoneController.text,
      _selectedCountry.callingCode,
    );
    if (phoneNumber == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid phone number.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await _signupRepository.createAccount(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        phoneNumber: phoneNumber,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account details saved successfully.')),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => HomeScreen(contentSource: widget.homeContentSource),
        ),
        (_) => false,
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_signupAuthErrorMessage(error))));
    } on SignupProfileSaveFailure catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _openHomeAfterSocialSignIn() {
    if (!mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => HomeScreen(contentSource: widget.homeContentSource),
      ),
      (_) => false,
    );
  }

  Future<void> _signUpWithGoogle() async {
    setState(() => _isSigningInWithGoogle = true);
    try {
      await _googleAuthService.signIn();
      _openHomeAfterSocialSignIn();
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_googleAuthErrorMessage(error))));
      }
    } on GoogleAuthFailure catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _isSigningInWithGoogle = false);
    }
  }

  Future<void> _signUpWithFacebook() async {
    setState(() => _isSigningInWithFacebook = true);
    try {
      await _facebookAuthService.signIn();
      _openHomeAfterSocialSignIn();
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_facebookAuthErrorMessage(error))),
        );
      }
    } on FacebookAuthFailure catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _isSigningInWithFacebook = false);
    }
  }

  Future<void> _chooseCountry() async {
    final country = await showModalBottomSheet<_PhoneCountry>(
      context: context,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            const Text(
              'Select country',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final country in _phoneCountries)
              ListTile(
                leading: Text(
                  country.flag,
                  style: const TextStyle(fontSize: 22),
                ),
                title: Text(country.name),
                trailing: Text(country.callingCode),
                onTap: () => Navigator.of(context).pop(country),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (country != null && mounted) {
      setState(() => _selectedCountry = country);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final height = constraints.maxHeight < 754
                  ? 754.0
                  : constraints.maxHeight;

              return SingleChildScrollView(
                child: SizedBox(
                  height: height,
                  child: Stack(
                    children: [
                      Positioned(
                        top: height * 0.14,
                        left: 0,
                        right: 0,
                        child: const Text(
                          'Create Account',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            color: SignUpScreen.headingColor,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                          ),
                        ),
                      ),
                      Positioned(
                        top: height * 0.197,
                        left: 0,
                        right: 0,
                        child: const Text(
                          'Sign Up',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            color: SignUpScreen.headingColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Positioned(
                        top: height * 0.32,
                        left: 30,
                        right: 30,
                        height: 48,
                        child: _SignUpField(
                          fieldKey: const ValueKey('signup-email'),
                          controller: _emailController,
                          hintText: 'Email',
                          prefixIcon: Icons.mail_outline,
                          keyboardType: TextInputType.emailAddress,
                        ),
                      ),
                      Positioned(
                        top: height * 0.41,
                        left: 30,
                        right: 30,
                        height: 48,
                        child: _SignUpField(
                          fieldKey: const ValueKey('signup-password'),
                          controller: _passwordController,
                          hintText: 'Special Characters',
                          prefixIcon: Icons.lock_outline,
                          obscureText: !_passwordVisible,
                          onToggleVisibility: () {
                            setState(() {
                              _passwordVisible = !_passwordVisible;
                            });
                          },
                          isPasswordVisible: _passwordVisible,
                        ),
                      ),
                      Positioned(
                        top: height * 0.50,
                        left: 30,
                        right: 30,
                        height: 48,
                        child: _SignUpField(
                          fieldKey: const ValueKey('signup-repeat-password'),
                          controller: _repeatPasswordController,
                          hintText: 'Repeat Password',
                          prefixIcon: Icons.lock_outline,
                          obscureText: !_repeatPasswordVisible,
                          onToggleVisibility: () {
                            setState(() {
                              _repeatPasswordVisible = !_repeatPasswordVisible;
                            });
                          },
                          isPasswordVisible: _repeatPasswordVisible,
                        ),
                      ),
                      Positioned(
                        top: height * 0.59,
                        left: 30,
                        right: 30,
                        height: 48,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(
                              color: SignUpScreen.fieldBorderColor,
                            ),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 14),
                              GestureDetector(
                                key: const ValueKey('signup-country-picker'),
                                onTap: _chooseCountry,
                                child: Text(
                                  _selectedCountry.flag,
                                  style: const TextStyle(fontSize: 17),
                                ),
                              ),
                              const SizedBox(width: 7),
                              GestureDetector(
                                onTap: _chooseCountry,
                                child: Text(
                                  _selectedCountry.callingCode,
                                  style: const TextStyle(
                                    color: Color(0xFFB0B8C2),
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down,
                                color: LoginScreen.accentColor,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  key: const ValueKey('signup-phone'),
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    hintText: 'Mobile Number',
                                    hintStyle: TextStyle(
                                      color: SignUpScreen.hintColor,
                                      fontSize: 14,
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: height * 0.744,
                        left: 30,
                        right: 30,
                        height: 60,
                        child: Material(
                          key: const ValueKey('signup-next'),
                          color: LoginScreen.buttonColor,
                          borderRadius: BorderRadius.circular(32),
                          child: InkWell(
                            onTap: _isSubmitting ? null : _submit,
                            borderRadius: BorderRadius.circular(32),
                            child: Center(
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'NEXT',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: height * 0.86,
                        left: 0,
                        right: 0,
                        child: const Text(
                          'Or Continue With',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.black, fontSize: 13),
                        ),
                      ),
                      Positioned(
                        top: height * 0.904,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Image.asset(
                            'assets/images/signup_social_buttons.png',
                            key: const ValueKey('signup-social-buttons'),
                            width: 352,
                            height: 72,
                            fit: BoxFit.contain,
                            semanticLabel:
                                'Continue with Apple, Google or Facebook',
                          ),
                        ),
                      ),
                      Positioned(
                        top: height * 0.904,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: SizedBox(
                            width: 352,
                            height: 72,
                            child: LayoutBuilder(
                              builder: (context, socialConstraints) => Stack(
                                children: [
                                  Positioned(
                                    left: socialConstraints.maxWidth / 3,
                                    top: 0,
                                    bottom: 0,
                                    width: socialConstraints.maxWidth / 3,
                                    child: Semantics(
                                      button: true,
                                      label: 'Sign up with Google',
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          key: const ValueKey(
                                            'signup-google-sign-in',
                                          ),
                                          onTap: _isSigningInWithGoogle
                                              ? null
                                              : _signUpWithGoogle,
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          child: _isSigningInWithGoogle
                                              ? const Center(
                                                  child: SizedBox(
                                                    width: 22,
                                                    height: 22,
                                                    child:
                                                        CircularProgressIndicator(
                                                          color: LoginScreen
                                                              .buttonColor,
                                                          strokeWidth: 2,
                                                        ),
                                                  ),
                                                )
                                              : const SizedBox.expand(),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 0,
                                    top: 0,
                                    bottom: 0,
                                    width: socialConstraints.maxWidth / 3,
                                    child: Semantics(
                                      button: true,
                                      label: 'Sign up with Facebook',
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          key: const ValueKey(
                                            'signup-facebook-sign-in',
                                          ),
                                          onTap: _isSigningInWithFacebook
                                              ? null
                                              : _signUpWithFacebook,
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          child: _isSigningInWithFacebook
                                              ? const Center(
                                                  child: SizedBox(
                                                    width: 22,
                                                    height: 22,
                                                    child:
                                                        CircularProgressIndicator(
                                                          color: LoginScreen
                                                              .buttonColor,
                                                          strokeWidth: 2,
                                                        ),
                                                  ),
                                                )
                                              : const SizedBox.expand(),
                                        ),
                                      ),
                                    ),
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
            },
          ),
        ),
      ),
    );
  }
}

class _SignUpField extends StatelessWidget {
  const _SignUpField({
    required this.fieldKey,
    required this.controller,
    required this.hintText,
    required this.prefixIcon,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.onToggleVisibility,
    this.isPasswordVisible = false,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String hintText;
  final IconData prefixIcon;
  final TextInputType keyboardType;
  final bool obscureText;
  final VoidCallback? onToggleVisibility;
  final bool isPasswordVisible;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: SignUpScreen.fieldBorderColor),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          Icon(prefixIcon, color: const Color(0xFFCCCCCC), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              key: fieldKey,
              controller: controller,
              keyboardType: keyboardType,
              obscureText: obscureText,
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: const TextStyle(
                  color: SignUpScreen.hintColor,
                  fontSize: 14,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (onToggleVisibility != null)
            IconButton(
              onPressed: onToggleVisibility,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: Icon(
                isPasswordVisible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: const Color(0xFFCCCCCC),
                size: 18,
              ),
            )
          else
            const SizedBox(width: 14),
        ],
      ),
    );
  }
}

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.verificationId,
    required this.phoneNumber,
    required this.authService,
    this.homeContentSource,
  });

  final Future<String> verificationId;
  final String phoneNumber;
  final PhoneAuthService authService;
  final HomeContentSource? homeContentSource;

  static const titleColor = Color(0xFF1E232C);
  static const descriptionColor = Color(0xFF8391A1);
  static const buttonColor = Color(0xFF1A9EB7);

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _codeController = TextEditingController();
  final _codeFocusNode = FocusNode();
  String? _verificationId;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    _codeFocusNode.addListener(_handleCodeFocusChange);
    widget.verificationId.then<void>((id) {
      if (mounted) setState(() => _verificationId = id);
    }, onError: (Object error, StackTrace stackTrace) {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _codeFocusNode.requestFocus();
    });
  }

  void _handleCodeFocusChange() {
    if (mounted) setState(() {});
  }

  Future<void> _verifyOtp() async {
    final code = _codeController.text;
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter all 6 digits of the verification code.'),
        ),
      );
      return;
    }
    final verificationId = _verificationId;
    if (verificationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sending your code. Please wait a moment.'),
        ),
      );
      return;
    }

    setState(() => _isVerifying = true);
    try {
      await widget.authService.verifyCode(
        verificationId: verificationId,
        smsCode: code,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => HomeScreen(contentSource: widget.homeContentSource),
        ),
        (_) => false,
      );
    } on PhoneAuthFailure catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  @override
  void dispose() {
    _codeFocusNode.removeListener(_handleCodeFocusChange);
    _codeController.dispose();
    _codeFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
              final fullHeight = constraints.maxHeight + keyboardInset;
              final height = keyboardInset > 0 ? fullHeight - 28 : fullHeight;
              final digitWidth = (constraints.maxWidth - 88) / 6;

              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: SizedBox(
                  height: height,
                  child: Stack(
                    children: [
                      Positioned(
                        top: height * 0.075,
                        left: 20,
                        child: Material(
                          color: const Color(0xFFE9F7F9),
                          shape: const CircleBorder(),
                          child: InkWell(
                            key: const ValueKey('otp-back'),
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.of(context).maybePop(),
                            child: const SizedBox(
                              width: 46,
                              height: 46,
                              child: Icon(
                                Icons.arrow_back_ios_new,
                                color: LoginScreen.buttonColor,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: height * 0.166,
                        left: 0,
                        right: 0,
                        child: const Text(
                          'OTP Verification',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            color: OtpVerificationScreen.titleColor,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      Positioned(
                        top: height * 0.22,
                        left: 20,
                        right: 20,
                        child: Text(
                          _verificationId == null
                              ? 'Sending a 6-digit code to ${widget.phoneNumber}…'
                              : 'Enter the 6-digit verification code sent to ${widget.phoneNumber}.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            color: OtpVerificationScreen.descriptionColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            height: 1.5,
                          ),
                        ),
                      ),
                      Positioned(
                        top: height * 0.314,
                        left: 24,
                        right: 24,
                        height: 54,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(6, (index) {
                            final digits = _codeController.text;
                            final isCurrentDigit =
                                _codeFocusNode.hasFocus &&
                                index == digits.length &&
                                digits.length < 6;
                            return GestureDetector(
                              onTap: () => _codeFocusNode.requestFocus(),
                              child: Container(
                                width: digitWidth,
                                height: 54,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isCurrentDigit
                                        ? LoginScreen.buttonColor
                                        : const Color(0xFFF2F2F2),
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x0A000000),
                                      blurRadius: 8,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  index < digits.length ? digits[index] : '',
                                  style: const TextStyle(
                                    color: OtpVerificationScreen.titleColor,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      Positioned(
                        top: height * 0.314,
                        left: 24,
                        right: 24,
                        height: 54,
                        child: TextField(
                          key: const ValueKey('otp-code-input'),
                          controller: _codeController,
                          focusNode: _codeFocusNode,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          maxLength: 6,
                          showCursor: false,
                          cursorColor: Colors.transparent,
                          enableInteractiveSelection: false,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          style: const TextStyle(
                            color: Colors.transparent,
                            fontSize: 1,
                          ),
                          decoration: const InputDecoration(
                            counterText: '',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _verifyOtp(),
                        ),
                      ),
                      Positioned(
                        top: height * 0.314 + 54 + height * 0.035,
                        left: 30,
                        right: 30,
                        height: 60,
                        child: Material(
                          key: const ValueKey('otp-verify-button'),
                          color: OtpVerificationScreen.buttonColor,
                          borderRadius: BorderRadius.circular(32),
                          child: InkWell(
                            onTap: _isVerifying ? null : _verifyOtp,
                            borderRadius: BorderRadius.circular(32),
                            child: Center(
                              child: _isVerifying
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'VERIFY',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LoginGlow extends StatelessWidget {
  const _LoginGlow({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: 240,
        height: 240,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.16), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.title,
    required this.illustrationAsset,
    required this.illustrationLabel,
    required this.illustrationKey,
    this.illustrationWidthFactor = 0.88,
    this.onSkip,
    this.onNext,
  });

  final String title;
  final String illustrationAsset;
  final String illustrationLabel;
  final Key illustrationKey;
  final double illustrationWidthFactor;
  final VoidCallback? onSkip;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: OnboardingScreen.backgroundColor,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: OnboardingScreen.backgroundColor,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final panelTop = constraints.maxHeight * 0.596;
            final panelHeight = constraints.maxHeight - panelTop;

            return Stack(
              children: [
                Positioned(
                  top: panelTop * 0.34,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Image.asset(
                      illustrationAsset,
                      key: illustrationKey,
                      width: constraints.maxWidth * illustrationWidthFactor,
                      fit: BoxFit.contain,
                      semanticLabel: illustrationLabel,
                    ),
                  ),
                ),
                Positioned(
                  top: panelTop,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    key: const ValueKey('onboarding-panel'),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(42),
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          top: panelHeight * 0.19,
                          left: 16,
                          right: 16,
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: OnboardingScreen.titleColor,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Positioned(
                          top: panelHeight * 0.37,
                          left: 16,
                          right: 16,
                          child: const Text(
                            'Lorem ipsum dolor sit amet, consectetur adipiscing elit. '
                            'Pharetra quam elementum massa, viverra. Ut turpis '
                            'consectetur.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: OnboardingScreen.descriptionColor,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: panelHeight * 0.085,
                          height: 56,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              InkWell(
                                key: const ValueKey('onboarding-skip'),
                                onTap: onSkip,
                                child: const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Text(
                                    'Skip>>',
                                    style: TextStyle(
                                      color: OnboardingScreen.controlColor,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: constraints.maxWidth * 0.10,
                                child: InkWell(
                                  key: const ValueKey('onboarding-next'),
                                  onTap: onNext,
                                  customBorder: const CircleBorder(),
                                  child: Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: OnboardingScreen.controlColor,
                                        width: 1,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(5),
                                      child: DecoratedBox(
                                        decoration: const BoxDecoration(
                                          color: OnboardingScreen.controlColor,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.arrow_forward,
                                          color: Colors.white,
                                          size: 23,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class SplashToOnboardingScreen extends StatefulWidget {
  const SplashToOnboardingScreen({super.key});

  @override
  State<SplashToOnboardingScreen> createState() =>
      _SplashToOnboardingScreenState();
}

class _SplashToOnboardingScreenState extends State<SplashToOnboardingScreen> {
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _navigationTimer = Timer(const Duration(seconds: 6), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const OnboardingScreen()),
      );
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const SplashScreen();
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.contentSource});

  final HomeContentSource? contentSource;

  static const accentColor = Color(0xFFFFAF00);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeContentSource _contentSource =
      widget.contentSource ?? FirestoreHomeContentSource();
  late final StoreRepository _storeRepository = StoreRepository();
  late Future<HomeContent> _contentFuture = _contentSource.load();
  int _currentBannerIndex = 0;
  int _selectedTabIndex = -1;
  int _selectedBottomIndex = 0;
  String? _selectedCategoryId;
  String _searchQuery = '';
  Set<String> _favoriteIds = <String>{};
  StreamSubscription<Set<String>>? _favoriteSubscription;

  @override
  void initState() {
    super.initState();
    _favoriteSubscription = _storeRepository.watchFavorites().listen((ids) {
      if (mounted) setState(() => _favoriteIds = ids);
    });
  }

  @override
  void dispose() {
    _favoriteSubscription?.cancel();
    super.dispose();
  }

  void _retryContentLoad() {
    setState(() {
      _contentFuture = _contentSource.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: FutureBuilder<HomeContent>(
            future: _contentFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: HomeScreen.accentColor,
                  ),
                );
              }
              if (snapshot.hasError) return _buildLoadError(snapshot.error!);
              final content = snapshot.data;
              if (content == null) {
                return _buildLoadError(
                  StateError('Firestore returned no home-content data.'),
                );
              }

              return Column(
                children: [
                  Expanded(
                    child: IndexedStack(
                      index: _selectedBottomIndex,
                      children: [
                        _buildHomeTab(content, screenWidth),
                        _StoreCategoryPage(
                          content: content,
                          selectedCategoryId: _selectedCategoryId,
                          favoriteIds: _favoriteIds,
                          onSelectCategory: (category) =>
                              setState(() => _selectedCategoryId = category.id),
                          onAddToCart: _addToCart,
                          onToggleFavorite: _toggleFavorite,
                        ),
                        _MessagesPage(repository: _storeRepository),
                        _CartPage(repository: _storeRepository),
                        _PrivatePage(onSignOut: _signOut),
                      ],
                    ),
                  ),
                  _buildBottomNavigation(screenWidth),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHomeTab(HomeContent content, double screenWidth) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: SizedBox(
            width: (screenWidth - 40).clamp(0.0, 331.0).toDouble(),
            height: 34,
            child: Stack(
              children: [
                Image.asset(
                  'assets/images/home_header.png',
                  key: const ValueKey('home-header'),
                  width: (screenWidth - 40).clamp(0.0, 331.0).toDouble(),
                  height: 34,
                  fit: BoxFit.fill,
                  semanticLabel: 'UxeLoft home toolbar',
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  width: 38,
                  height: 34,
                  child: Semantics(
                    label: 'Open categories',
                    button: true,
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _selectedCategoryId = null;
                        _selectedBottomIndex = 1;
                      }),
                      behavior: HitTestBehavior.opaque,
                    ),
                  ),
                ),
                Positioned(
                  right: 18,
                  top: 0,
                  width: 40,
                  height: 34,
                  child: Semantics(
                    label: 'Search products',
                    button: true,
                    child: GestureDetector(
                      onTap: _openSearch,
                      behavior: HitTestBehavior.opaque,
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  width: 34,
                  height: 34,
                  child: Semantics(
                    label: 'Scan product barcode',
                    button: true,
                    child: GestureDetector(
                      onTap: _scanProduct,
                      behavior: HitTestBehavior.opaque,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(child: _buildContent(context, content, screenWidth)),
      ],
    );
  }

  Widget _buildBottomNavigation(double screenWidth) {
    const items = [
      (Icons.home_filled, 'Home'),
      (Icons.grid_view_rounded, 'Category'),
      (Icons.chat_bubble_outline_rounded, 'Message'),
      (Icons.shopping_cart_outlined, 'Cart'),
      (Icons.person_outline_rounded, 'Private'),
    ];

    return StreamBuilder<List<CartEntry>>(
      stream: _storeRepository.watchCart(),
      builder: (context, snapshot) {
        final cartCount =
            snapshot.data?.fold<int>(0, (sum, item) => sum + item.quantity) ??
            0;
        return Container(
          key: const ValueKey('home-bottom-navigation'),
          height: (screenWidth * 90.7 / 375).clamp(72.0, 100.0),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFECECEC))),
          ),
          child: Row(
            children: List.generate(items.length, (index) {
              final selected = index == _selectedBottomIndex;
              final color = selected
                  ? HomeScreen.accentColor
                  : const Color(0xFFB8B8B8);
              return Expanded(
                child: InkWell(
                  key: ValueKey('home-nav-${items[index].$2.toLowerCase()}'),
                  onTap: () => setState(() => _selectedBottomIndex = index),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 13, bottom: 5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(items[index].$1, size: 19, color: color),
                            if (index == 3 && cartCount > 0)
                              Positioned(
                                right: -10,
                                top: -7,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFE74747),
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  child: Text(
                                    cartCount > 99 ? '99+' : '$cartCount',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          items[index].$2,
                          maxLines: 1,
                          style: TextStyle(
                            color: color,
                            fontSize: 9,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }

  Future<void> _addToCart(HomeProduct product) async {
    try {
      await _storeRepository.addToCart(product);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${product.name} added to cart')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not add item: $error')));
    }
  }

  Future<void> _toggleFavorite(HomeProduct product) async {
    final wasFavorite = _favoriteIds.contains(product.id);
    setState(() {
      if (wasFavorite) {
        _favoriteIds.remove(product.id);
      } else {
        _favoriteIds.add(product.id);
      }
    });
    try {
      await _storeRepository.toggleFavorite(product, isFavorite: wasFavorite);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              wasFavorite ? 'Removed from favourites' : 'Added to favourites',
            ),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (wasFavorite) {
          _favoriteIds.add(product.id);
        } else {
          _favoriteIds.remove(product.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update favourite: $error')),
      );
    }
  }

  Future<void> _openSearch() async {
    final content = await _contentFuture;
    if (!mounted) return;
    final controller = TextEditingController(text: _searchQuery);
    var query = _searchQuery;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final matches = content.products.where((product) {
            final normalized = query.trim().toLowerCase();
            return normalized.isEmpty ||
                product.name.toLowerCase().contains(normalized) ||
                product.id.toLowerCase().contains(normalized) ||
                (product.barcode?.contains(normalized) ?? false);
          }).toList();
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              MediaQuery.viewInsetsOf(context).bottom + 18,
            ),
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.65,
              child: Column(
                children: [
                  TextField(
                    controller: controller,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Search products',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        onPressed: () {
                          if (controller.text.isEmpty) {
                            Navigator.pop(sheetContext);
                          } else {
                            controller.clear();
                            setSheetState(() => query = '');
                          }
                        },
                        icon: const Icon(Icons.close),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onChanged: (value) => setSheetState(() => query = value),
                    onSubmitted: (value) {
                      setState(() {
                        _searchQuery = value.trim();
                        final recommendIndex = content.tabs.indexWhere(
                          (tab) =>
                              tab.id == 'recommend' ||
                              tab.label.toLowerCase() == 'recommend',
                        );
                        _selectedTabIndex = recommendIndex;
                      });
                      Navigator.pop(sheetContext);
                    },
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: matches.isEmpty
                        ? const Center(
                            child: Text(
                              'No matching products in the catalogue.',
                            ),
                          )
                        : ListView.builder(
                            itemCount: matches.length,
                            itemBuilder: (context, index) {
                              final product = matches[index];
                              return ListTile(
                                leading: SizedBox(
                                  width: 48,
                                  child: Image.asset(
                                    product.imageAsset,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                title: Text(product.name),
                                subtitle: Text(
                                  '${product.currencySymbol}${product.price.toStringAsFixed(product.price % 1 == 0 ? 0 : 2)}',
                                ),
                                trailing: IconButton(
                                  tooltip: 'Add to cart',
                                  onPressed: () => _addToCart(product),
                                  icon: const Icon(
                                    Icons.add_shopping_cart,
                                    color: HomeScreen.accentColor,
                                  ),
                                ),
                                onTap: () {
                                  setState(() {
                                    _searchQuery = product.name;
                                    final recommendIndex = content.tabs
                                        .indexWhere(
                                          (tab) =>
                                              tab.id == 'recommend' ||
                                              tab.label.toLowerCase() ==
                                                  'recommend',
                                        );
                                    _selectedTabIndex = recommendIndex;
                                  });
                                  Navigator.pop(sheetContext);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    controller.dispose();
  }

  Future<void> _scanProduct() async {
    final barcode = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const _BarcodeScannerPage()),
    );
    if (!mounted || barcode == null || barcode.isEmpty) return;
    final content = await _contentFuture;
    final code = barcode.trim().toLowerCase();
    HomeProduct? product;
    for (final candidate in content.products) {
      if (candidate.barcode?.toLowerCase() == code ||
          candidate.id.toLowerCase() == code ||
          candidate.name.toLowerCase() == code) {
        product = candidate;
        break;
      }
    }
    if (product != null) {
      await _addToCart(product);
    } else {
      setState(() {
        _searchQuery = barcode.trim();
        final recommendIndex = content.tabs.indexWhere(
          (tab) =>
              tab.id == 'recommend' || tab.label.toLowerCase() == 'recommend',
        );
        _selectedTabIndex = recommendIndex;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Scanned "$barcode"; no matching product is in the catalogue.',
          ),
        ),
      );
    }
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    try {
      await FacebookAuth.instance.logOut();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Widget _buildLoadError(Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Could not load home content from Firebase.',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Color(0xFF777777)),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _retryContentLoad,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    HomeContent content,
    double screenWidth,
  ) {
    final bannerHeight = screenWidth * 210.91 / 375;
    var selectedTabIndex = _selectedTabIndex;
    if (selectedTabIndex < 0 || selectedTabIndex >= content.tabs.length) {
      selectedTabIndex = content.tabs.indexWhere((tab) => tab.selected);
      if (selectedTabIndex < 0) selectedTabIndex = 0;
    }
    final selectedTab = content.tabs.isEmpty
        ? null
        : content.tabs[selectedTabIndex];
    final tabFiltered = _productsForTab(content.products, selectedTab);
    final visibleProducts = _searchQuery.trim().isEmpty
        ? tabFiltered
        : tabFiltered
              .where(
                (product) =>
                    product.name.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ) ||
                    product.id.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ) ||
                    (product.barcode?.contains(_searchQuery) ?? false),
              )
              .toList();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const SizedBox(height: 32),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Hi, ${content.userName}',
            style: const TextStyle(
              color: Color(0xFF000000),
              fontSize: 14,
              height: 1.3,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'What are you looking for today?',
            style: TextStyle(
              color: Color(0xFF000000),
              fontSize: 24,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (content.banners.isEmpty)
          _emptyCollection('home_banners', bannerHeight)
        else
          SizedBox(
            height: bannerHeight,
            child: PageView.builder(
              itemCount: content.banners.length,
              onPageChanged: (index) {
                setState(() => _currentBannerIndex = index);
              },
              itemBuilder: (context, index) {
                final banner = content.banners[index];
                return Image.asset(
                  banner.imageAsset,
                  key: ValueKey(
                    index == 0 ? 'home-banner' : 'home-banner-${banner.id}',
                  ),
                  width: screenWidth,
                  height: bannerHeight,
                  fit: BoxFit.fill,
                  semanticLabel: 'Shopping offer ${index + 1}',
                );
              },
            ),
          ),
        if (content.banners.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 27),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                content.banners.length,
                (index) => Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: index == _currentBannerIndex
                        ? HomeScreen.accentColor
                        : const Color(0xFFD9D9D9),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        _buildTabs(content.tabs, selectedTabIndex),
        Padding(
          padding: const EdgeInsets.only(top: 16, right: 17, bottom: 14),
          child: Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: () => setState(() {
                _selectedCategoryId = null;
                _selectedBottomIndex = 1;
              }),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Text(
                  'See More',
                  style: TextStyle(
                    color: HomeScreen.accentColor,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ),
            ),
          ),
        ),
        _buildCategories(content.categories),
        const SizedBox(height: 30),
        if (_searchQuery.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Search: $_searchQuery',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _searchQuery = ''),
                  child: const Text('Clear'),
                ),
              ],
            ),
          ),
        _buildProducts(visibleProducts, screenWidth),
        const SizedBox(height: 24),
      ],
    );
  }

  List<HomeProduct> _productsForTab(List<HomeProduct> products, HomeTab? tab) {
    if (tab == null ||
        tab.id == 'recommend' ||
        tab.label.toLowerCase() == 'recommend') {
      return products;
    }
    final aliases = <String, Set<String>>{
      'cell-phone': {'cell-phone', 'mobiles', 'mobile', 'phones'},
      'car-products': {'car-products', 'car', 'automotive'},
      'department-store': {'department-store', 'home', 'fashion', 'beauty'},
    };
    final accepted = aliases[tab.id] ?? {tab.id};
    return products.where((product) {
      final target = product.tabId ?? product.categoryId;
      return target != null && accepted.contains(target.toLowerCase());
    }).toList();
  }

  Widget _buildTabs(List<HomeTab> tabs, int selectedTabIndex) {
    if (tabs.isEmpty) return _emptyCollection('home_tabs', 20);

    return SizedBox(
      key: const ValueKey('home-tab-labels'),
      height: 20,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: tabs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 24),
        itemBuilder: (context, index) {
          final tab = tabs[index];
          final isSelected = index == selectedTabIndex;
          return InkWell(
            onTap: () => setState(() {
              _selectedTabIndex = index;
              _searchQuery = '';
            }),
            child: Center(
              child: Text(
                tab.label,
                style: TextStyle(
                  color: isSelected
                      ? HomeScreen.accentColor
                      : const Color(0xFF000000),
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategories(List<HomeCategory> categories) {
    if (categories.isEmpty) {
      return _emptyCollection('home_categories', 72);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: categories.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          crossAxisSpacing: 8,
          mainAxisSpacing: 18,
          childAspectRatio: 1,
        ),
        itemBuilder: (context, index) {
          final category = categories[index];
          return InkWell(
            onTap: () => setState(() {
              _selectedCategoryId = category.id;
              _selectedBottomIndex = 1;
            }),
            borderRadius: BorderRadius.circular(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRect(
                  child: SizedBox(
                    width: 55,
                    height: 45,
                    child: Image.asset(
                      category.imageAsset,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      semanticLabel: category.name,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  category.name,
                  key: ValueKey('home-category-${category.id}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF5C5C5C),
                    fontSize: 10,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProducts(List<HomeProduct> products, double screenWidth) {
    if (products.isEmpty) {
      return const SizedBox(
        height: 160,
        child: Center(
          child: Text(
            'No matching products yet. Add products for this section in Firebase.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF777777), fontSize: 12),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: products.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 25,
          mainAxisSpacing: 16,
          childAspectRatio: 155 / 227,
        ),
        itemBuilder: (context, index) => _HomeProductCard(
          product: products[index],
          width: (screenWidth - 65) / 2,
          onAdd: () => _addToCart(products[index]),
          isFavorite: _favoriteIds.contains(products[index].id),
          onToggleFavorite: () => _toggleFavorite(products[index]),
        ),
      ),
    );
  }

  Widget _emptyCollection(String collection, double height) {
    return SizedBox(
      height: height,
      child: Center(
        child: Text(
          'Add active documents to "$collection" in Firestore.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF777777), fontSize: 12),
        ),
      ),
    );
  }
}

class _StoreCategoryPage extends StatelessWidget {
  const _StoreCategoryPage({
    required this.content,
    required this.selectedCategoryId,
    required this.favoriteIds,
    required this.onSelectCategory,
    required this.onAddToCart,
    required this.onToggleFavorite,
  });

  final HomeContent content;
  final String? selectedCategoryId;
  final Set<String> favoriteIds;
  final ValueChanged<HomeCategory> onSelectCategory;
  final Future<void> Function(HomeProduct) onAddToCart;
  final Future<void> Function(HomeProduct) onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final selectedCategory = content.categories
        .cast<HomeCategory?>()
        .firstWhere(
          (category) => category?.id == selectedCategoryId,
          orElse: () => null,
        );
    final products = selectedCategory == null
        ? content.products
        : content.products
              .where((product) => product.categoryId == selectedCategory.id)
              .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 18),
          child: Text(
            'Categories',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
          ),
        ),
        SizedBox(
          height: 96,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            scrollDirection: Axis.horizontal,
            itemCount: content.categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = content.categories[index];
              final selected = category.id == selectedCategory?.id;
              return InkWell(
                onTap: () => onSelectCategory(category),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 74,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFFFF8E6)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? HomeScreen.accentColor
                          : const Color(0xFFF1F1F1),
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: Image.asset(
                          category.imageAsset,
                          fit: BoxFit.contain,
                        ),
                      ),
                      Text(
                        category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          child: Text(
            selectedCategory?.name ?? 'All Products',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: products.isEmpty
              ? Center(
                  child: Text(
                    'No products in ${selectedCategory?.name ?? 'this category'} yet.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF888888)),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
                  itemCount: products.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 0.68,
                  ),
                  itemBuilder: (context, index) => _HomeProductCard(
                    product: products[index],
                    width: (MediaQuery.sizeOf(context).width - 50) / 2,
                    onAdd: () => onAddToCart(products[index]),
                    isFavorite: favoriteIds.contains(products[index].id),
                    onToggleFavorite: () => onToggleFavorite(products[index]),
                  ),
                ),
        ),
      ],
    );
  }
}

class _BarcodeScannerPage extends StatefulWidget {
  const _BarcodeScannerPage();

  @override
  State<_BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<_BarcodeScannerPage> {
  bool _didScan = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scan product barcode'),
        foregroundColor: Colors.white,
        backgroundColor: Colors.black,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            onDetect: (capture) {
              if (_didScan) return;
              final values = capture.barcodes
                  .map((barcode) => barcode.rawValue)
                  .whereType<String>();
              final value = values.isEmpty ? null : values.first;
              if (value == null || value.isEmpty) return;
              _didScan = true;
              Navigator.of(context).pop(value);
            },
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 280,
                height: 170,
                decoration: BoxDecoration(
                  border: Border.all(color: HomeScreen.accentColor, width: 3),
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 24,
            right: 24,
            bottom: 44,
            child: Text(
              'Place the product barcode inside the frame',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartPage extends StatelessWidget {
  const _CartPage({required this.repository});

  final StoreRepository repository;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 18),
          child: Text(
            'My Cart',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<CartEntry>>(
            stream: repository.watchCart(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('Could not load cart: ${snapshot.error}'),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: HomeScreen.accentColor,
                  ),
                );
              }
              final entries = snapshot.data!;
              if (entries.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        size: 52,
                        color: Color(0xFFBDBDBD),
                      ),
                      SizedBox(height: 12),
                      Text('Your cart is empty'),
                      SizedBox(height: 4),
                      Text(
                        'Add something you like from the store.',
                        style: TextStyle(color: Color(0xFF888888)),
                      ),
                    ],
                  ),
                );
              }

              final total = entries.fold<double>(
                0,
                (sum, item) => sum + item.price * item.quantity,
              );
              return Column(
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) => _CartRow(
                        item: entries[index],
                        repository: repository,
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                '${entries.first.currencySymbol}${total.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF1A9EB7),
                              ),
                              onPressed: () async {
                                try {
                                  await repository.checkout(entries);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Order placed successfully.',
                                      ),
                                    ),
                                  );
                                } catch (error) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Checkout failed: $error'),
                                    ),
                                  );
                                }
                              },
                              child: const Text('CHECK OUT'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({required this.item, required this.repository});

  final CartEntry item;
  final StoreRepository repository;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            height: 70,
            child: Image.asset(item.imageAsset, fit: BoxFit.contain),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text('${item.currencySymbol}${item.price.toStringAsFixed(2)}'),
                Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          repository.setQuantity(item.id, item.quantity - 1),
                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                    ),
                    Text('${item.quantity}'),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          repository.setQuantity(item.id, item.quantity + 1),
                      icon: const Icon(Icons.add_circle_outline, size: 20),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove item',
            onPressed: () => repository.removeFromCart(item.id),
            icon: const Icon(Icons.delete_outline, color: Color(0xFF888888)),
          ),
        ],
      ),
    );
  }
}

class _MessagesPage extends StatefulWidget {
  const _MessagesPage({required this.repository});

  final StoreRepository repository;

  @override
  State<_MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<_MessagesPage> {
  final _messageController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final message = _messageController.text.trim();
    if (message.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.repository.sendMessage(message);
      _messageController.clear();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Message could not be sent: $error')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 18),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Messages',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<SupportMessage>>(
            stream: widget.repository.watchMessages(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('Could not load messages: ${snapshot.error}'),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: HomeScreen.accentColor,
                  ),
                );
              }
              final messages = snapshot.data!;
              if (messages.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 48,
                          color: Color(0xFFBDBDBD),
                        ),
                        SizedBox(height: 12),
                        Text('No messages yet'),
                        SizedBox(height: 4),
                        Text(
                          'Send a message below to contact the store.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF888888)),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: messages.length,
                itemBuilder: (context, index) => Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9F7F9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(messages[index].text),
                  ),
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    maxLength: 2000,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Write a message',
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : _send,
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF1A9EB7),
                  ),
                  icon: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PrivatePage extends StatelessWidget {
  const _PrivatePage({required this.onSignOut});

  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final title = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!.trim()
        : (user?.email?.split('@').first ?? 'My account');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 4),
        const Text(
          'My Profile',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 28),
        CircleAvatar(
          radius: 38,
          backgroundColor: const Color(0xFFE9F7F9),
          child: Text(
            title.isEmpty ? '?' : title[0].toUpperCase(),
            style: const TextStyle(
              color: Color(0xFF1A9EB7),
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 24),
        if (user?.email != null)
          ListTile(
            leading: const Icon(Icons.email_outlined),
            title: const Text('Email'),
            subtitle: Text(user!.email!),
          ),
        if (user?.phoneNumber != null)
          ListTile(
            leading: const Icon(Icons.phone_outlined),
            title: const Text('Phone'),
            subtitle: Text(user!.phoneNumber!),
          ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: onSignOut,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
      ],
    );
  }
}

class _HomeProductCard extends StatelessWidget {
  const _HomeProductCard({
    required this.product,
    required this.width,
    required this.onAdd,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  final HomeProduct product;
  final double width;
  final VoidCallback onAdd;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final price = product.price % 1 == 0
        ? product.price.toStringAsFixed(0)
        : product.price.toStringAsFixed(2);

    return Container(
      key: ValueKey('home-product-${product.id}'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  key: ValueKey('home-product-favorite-${product.id}'),
                  onTap: onToggleFavorite,
                  borderRadius: BorderRadius.circular(20),
                  child: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    size: 17,
                    color: isFavorite
                        ? Colors.redAccent
                        : const Color(0xFF555555),
                  ),
                ),
                Icon(Icons.more_vert, size: 15, color: Colors.grey.shade600),
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: width * 0.66,
            child: Image.asset(
              product.imageAsset,
              fit: BoxFit.contain,
              semanticLabel: product.name,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  key: ValueKey('home-product-add-${product.id}'),
                  onTap: onAdd,
                  borderRadius: BorderRadius.circular(5),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: HomeScreen.accentColor,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          color: Colors.white,
                          size: 10,
                        ),
                        SizedBox(width: 3),
                        Text(
                          'Add',
                          style: TextStyle(color: Colors.white, fontSize: 9),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 3, 9, 0),
            child: Text(
              '${product.currencySymbol}$price',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 3, 9, 5),
            child: Row(
              children: [
                const Icon(Icons.star, color: HomeScreen.accentColor, size: 12),
                const SizedBox(width: 3),
                Text(
                  product.rating.toStringAsFixed(1),
                  style: const TextStyle(fontSize: 9),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${product.reviewCount} Reviews',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
