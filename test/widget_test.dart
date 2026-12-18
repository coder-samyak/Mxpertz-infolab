import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mxpertz/data/home_content.dart';
import 'package:mxpertz/data/signup_repository.dart';
import 'package:mxpertz/main.dart';

const _testHomeContent = HomeContent(
  userName: 'Firestore Buyer',
  banners: [
    HomeBanner(
      id: 'welcome-sale',
      imageAsset: 'assets/images/home_banner.png',
      order: 0,
    ),
  ],
  tabs: [
    HomeTab(id: 'recommend', label: 'Recommend', order: 0, selected: true),
    HomeTab(id: 'cell-phone', label: 'Cell Phone', order: 1, selected: false),
  ],
  categories: [
    HomeCategory(
      id: 'beauty',
      name: 'Beauty from Firestore',
      imageAsset: 'assets/images/category_beauty_icon.png',
      order: 0,
    ),
  ],
  products: [
    HomeProduct(
      id: 'multi-kit',
      name: 'Kit from Firestore',
      imageAsset: 'assets/images/product_multi_kit_image.png',
      price: 500.0,
      currencySymbol: r'$',
      rating: 4.6,
      reviewCount: 86,
      order: 0,
    ),
    HomeProduct(
      id: 'lipstick',
      name: 'Lipstick from Firestore',
      imageAsset: 'assets/images/product_lipstick_image.png',
      price: 400.0,
      currencySymbol: r'$',
      rating: 4.5,
      reviewCount: 42,
      order: 1,
    ),
  ],
);

class _FakeHomeContentSource implements HomeContentSource {
  const _FakeHomeContentSource();

  @override
  Future<HomeContent> load() async => _testHomeContent;
}

class _FakeSignupRepository implements SignupRepository {
  String? email;
  String? password;
  String? phoneNumber;

  @override
  Future<void> createAccount({
    required String email,
    required String password,
    required String phoneNumber,
  }) async {
    this.email = email;
    this.password = password;
    this.phoneNumber = phoneNumber;
  }
}

class _FakePhoneAuthService implements PhoneAuthService {
  _FakePhoneAuthService({this.verificationFailure});

  final String? verificationFailure;
  String? requestedPhoneNumber;
  String? verifiedCode;

  @override
  Future<void> requestCode({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String message) onVerificationFailed,
    required VoidCallback onAutoVerified,
  }) async {
    requestedPhoneNumber = phoneNumber;
    onCodeSent('test-verification-id');
  }

  @override
  Future<void> verifyCode({
    required String verificationId,
    required String smsCode,
  }) async {
    verifiedCode = smsCode;
    final failure = verificationFailure;
    if (failure != null) throw PhoneAuthFailure(failure);
  }
}

class _FakeGoogleAuthService implements GoogleAuthService {
  _FakeGoogleAuthService({this.failure});

  final String? failure;
  bool signedIn = false;

  @override
  Future<void> signIn() async {
    final message = failure;
    if (message != null) throw GoogleAuthFailure(message);
    signedIn = true;
  }
}

void main() {
  testWidgets('shows the UxeLoft logo centered on a white splash screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());

    final logo = find.byKey(const ValueKey('uxeloft-logo'));
    expect(logo, findsOneWidget);
    expect(tester.getCenter(logo), const Offset(195, 422));
    expect(tester.widget<Image>(logo).semanticLabel, 'UxeLoft logo');
    expect(tester.widget<Image>(logo).width, 150);
    expect(tester.widget<Image>(logo).height, 80);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      Colors.white,
    );
  });

  testWidgets('opens the payment onboarding screen after the splash', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    expect(find.byKey(const ValueKey('uxeloft-logo')), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    expect(find.byKey(const ValueKey('uxeloft-logo')), findsOneWidget);
    expect(find.text('ONLINE PAYMENT'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('ONLINE PAYMENT'), findsOneWidget);
    expect(find.textContaining('Lorem ipsum dolor sit amet'), findsOneWidget);
    expect(find.text('Skip>>'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('onboarding-illustration')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('onboarding-panel')), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      OnboardingScreen.backgroundColor,
    );

    final title = tester.widget<Text>(find.text('ONLINE PAYMENT'));
    expect(title.style?.color, const Color(0xFFFFAF00));
    final description = tester.widget<Text>(
      find.textContaining('Lorem ipsum dolor sit amet'),
    );
    expect(description.style?.color, const Color(0xFF8B8B8B));

    tester.view.physicalSize = const Size(800, 900);
    await tester.pump();

    expect(
      tester.getSize(find.byKey(const ValueKey('onboarding-panel'))).width,
      800,
    );
  });

  testWidgets('opens the shopping onboarding screen when Skip is tapped', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));

    await tester.tap(find.byKey(const ValueKey('onboarding-skip')));
    await tester.pumpAndSettle();

    expect(find.text('ONLINE SHOPPING'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('shopping-onboarding-illustration')),
      findsOneWidget,
    );
    expect(
      tester.widget<Text>(find.text('ONLINE SHOPPING')).style?.color,
      const Color(0xFFFFAF00),
    );
  });

  testWidgets('opens the shopping onboarding screen when arrow is tapped', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));

    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();

    expect(find.text('ONLINE SHOPPING'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('shopping-onboarding-illustration')),
      findsOneWidget,
    );
  });

  testWidgets('opens the delivery onboarding screen when Skip is tapped', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: OnboardingShoppingScreen()),
    );

    await tester.tap(find.byKey(const ValueKey('onboarding-skip')));
    await tester.pumpAndSettle();

    expect(find.text('HOME DELIVER SERVICE'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('delivery-onboarding-illustration')),
      findsOneWidget,
    );
    expect(
      tester.widget<Text>(find.text('HOME DELIVER SERVICE')).style?.color,
      const Color(0xFFFFAF00),
    );
  });

  testWidgets('opens the delivery onboarding screen when arrow is tapped', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: OnboardingShoppingScreen()),
    );

    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();

    expect(find.text('HOME DELIVER SERVICE'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('delivery-onboarding-illustration')),
      findsOneWidget,
    );
  });

  testWidgets('shows the login screen using the provided logo and buttons', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Login to continue'), findsOneWidget);
    expect(find.byKey(const ValueKey('login-logo')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-phone-number')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-get-otp')), findsOneWidget);
    expect(find.text('Or Continue With'), findsOneWidget);
    expect(find.byKey(const ValueKey('login-social-buttons')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-google-sign-in')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-sign-up')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-close')), findsOneWidget);
    expect(LoginScreen.accentColor, const Color(0xFFFF7D00));
  });

  testWidgets('shows the home screen with the supplied shopping artwork', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(contentSource: const _FakeHomeContentSource()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hi, Firestore Buyer'), findsOneWidget);
    expect(find.text('What are you looking for today?'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-header')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-banner')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-tab-labels')), findsOneWidget);
    expect(find.text('Beauty from Firestore'), findsOneWidget);
    expect(find.text('See More'), findsOneWidget);
    expect(HomeScreen.accentColor, const Color(0xFFFFAF00));
  });

  testWidgets('shows product cards and bottom navigation on the home screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(contentSource: const _FakeHomeContentSource()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('home-bottom-navigation')),
      findsOneWidget,
    );

    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('home-product-multi-kit')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('home-product-lipstick')), findsOneWidget);
  });

  testWidgets('opens the account creation screen from SIGN UP', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.tap(find.byKey(const ValueKey('login-sign-up')));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
    expect(find.byKey(const ValueKey('signup-email')), findsOneWidget);
    expect(find.byKey(const ValueKey('signup-password')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('signup-repeat-password')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('signup-phone')), findsOneWidget);
    expect(find.byKey(const ValueKey('signup-next')), findsOneWidget);
    expect(find.byKey(const ValueKey('signup-social-buttons')), findsOneWidget);

    final title = tester.widget<Text>(find.text('Create Account'));
    expect(title.style?.color, const Color(0xFF000000));
  });

  testWidgets('saves signup details before opening the Firestore home', (
    tester,
  ) async {
    final repository = _FakeSignupRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: SignUpScreen(
          signupRepository: repository,
          homeContentSource: const _FakeHomeContentSource(),
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('signup-email')),
      ' buyer@example.com ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('signup-password')),
      'secure-password',
    );
    await tester.enterText(
      find.byKey(const ValueKey('signup-repeat-password')),
      'secure-password',
    );
    await tester.enterText(
      find.byKey(const ValueKey('signup-phone')),
      '9876543210',
    );
    await tester.tap(find.byKey(const ValueKey('signup-next')));
    await tester.pumpAndSettle();

    expect(repository.email, 'buyer@example.com');
    expect(repository.password, 'secure-password');
    expect(repository.phoneNumber, '+919876543210');
    expect(find.text('Account details saved successfully.'), findsOneWidget);
    expect(find.text('Hi, Firestore Buyer'), findsOneWidget);
  });

  testWidgets('requires a phone number before requesting an OTP', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.tap(find.byKey(const ValueKey('login-get-otp')));
    await tester.pump();

    expect(find.text('Enter your phone number'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
  });

  testWidgets('opens Home after Google sign-in succeeds', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final googleAuthService = _FakeGoogleAuthService();
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          googleAuthService: googleAuthService,
          homeContentSource: const _FakeHomeContentSource(),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('login-google-sign-in')));
    await tester.pumpAndSettle();

    expect(googleAuthService.signedIn, isTrue);
    expect(find.text('Hi, Firestore Buyer'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsNothing);
  });

  testWidgets('keeps the login screen open when Google sign-in fails', (
    tester,
  ) async {
    final googleAuthService = _FakeGoogleAuthService(
      failure: 'Google sign-in was cancelled.',
    );
    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(googleAuthService: googleAuthService)),
    );

    await tester.tap(find.byKey(const ValueKey('login-google-sign-in')));
    await tester.pumpAndSettle();

    expect(find.text('Google sign-in was cancelled.'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
  });

  testWidgets(
    'opens and styles the OTP verification screen after phone entry',
    (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = _FakePhoneAuthService();
      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(
            authService: authService,
            homeContentSource: const _FakeHomeContentSource(),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const ValueKey('login-phone-number')),
        '9876543210',
      );
      await tester.tap(find.byKey(const ValueKey('login-get-otp')));
      await tester.pumpAndSettle();

      expect(authService.requestedPhoneNumber, '+919876543210');
      final title = tester.widget<Text>(find.text('OTP Verification'));
      expect(title.style?.fontFamily, 'Poppins');
      expect(title.style?.fontWeight, FontWeight.w700);
      expect(title.style?.fontSize, 20);
      expect(title.style?.height, 1.3);
      expect(title.style?.letterSpacing, -0.2);
      expect(title.style?.color, const Color(0xFF1E232C));

      final description = tester.widget<Text>(
        find.text('Enter the 6-digit verification code sent to +919876543210.'),
      );
      expect(description.style?.fontFamily, 'Poppins');
      expect(description.style?.fontWeight, FontWeight.w500);
      expect(description.style?.fontSize, 14);
      expect(description.style?.height, 1.5);
      expect(description.style?.color, const Color(0xFF8391A1));
      expect(find.byKey(const ValueKey('otp-digit-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('otp-digit-5')), findsOneWidget);
      expect(find.byKey(const ValueKey('otp-verify-button')), findsOneWidget);
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        Colors.white,
      );

      await tester.tap(find.byKey(const ValueKey('otp-verify-button')));
      await tester.pump();
      expect(
        find.text('Enter all 6 digits of the verification code.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('opens Home only after Firebase phone code verification', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authService = _FakePhoneAuthService();
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          authService: authService,
          homeContentSource: const _FakeHomeContentSource(),
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-phone-number')),
      '9876543210',
    );
    await tester.tap(find.byKey(const ValueKey('login-get-otp')));
    await tester.pumpAndSettle();

    for (var index = 0; index < 6; index++) {
      await tester.enterText(
        find.byKey(ValueKey('otp-digit-$index')),
        '${index + 1}',
      );
    }
    await tester.tap(find.byKey(const ValueKey('otp-verify-button')));
    await tester.pumpAndSettle();

    expect(authService.verifiedCode, '123456');
    expect(find.text('Hi, Firestore Buyer'), findsOneWidget);
    expect(find.text('OTP Verification'), findsNothing);
  });

  testWidgets('keeps the OTP screen open when verification fails', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authService = _FakePhoneAuthService(
      verificationFailure: 'That verification code is incorrect. Try again.',
    );
    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(authService: authService)),
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-phone-number')),
      '9876543210',
    );
    await tester.tap(find.byKey(const ValueKey('login-get-otp')));
    await tester.pumpAndSettle();

    for (var index = 0; index < 6; index++) {
      await tester.enterText(find.byKey(ValueKey('otp-digit-$index')), '1');
    }
    await tester.tap(find.byKey(const ValueKey('otp-verify-button')));
    await tester.pumpAndSettle();

    expect(
      find.text('That verification code is incorrect. Try again.'),
      findsOneWidget,
    );
    expect(find.text('OTP Verification'), findsOneWidget);
    expect(find.text('Hi, Andrea'), findsNothing);
  });

  testWidgets('opens the login screen from delivery Skip', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: OnboardingDeliveryScreen()),
    );

    await tester.tap(find.byKey(const ValueKey('onboarding-skip')));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back!'), findsOneWidget);
  });

  testWidgets('opens the login screen from delivery arrow', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: OnboardingDeliveryScreen()),
    );

    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back!'), findsOneWidget);
  });
}
