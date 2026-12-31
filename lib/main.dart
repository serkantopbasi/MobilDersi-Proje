import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/chat_reports_provider.dart';
import 'providers/claims_provider.dart';
import 'providers/items_provider.dart';
import 'providers/live_share_provider.dart';
import 'providers/location_provider.dart';
import 'providers/messages_provider.dart';
import 'providers/notifications_provider.dart';
import 'providers/photo_provider.dart';
import 'providers/reference_provider.dart';
import 'providers/reports_provider.dart';
import 'providers/role_permissions_provider.dart';
import 'providers/saved_search_provider.dart';
import 'providers/settings_provider.dart';
import 'repositories/account_repository.dart';
import 'repositories/admin_user_repository.dart';
import 'repositories/audit_entry.dart';
import 'providers/favorites_provider.dart';
import 'repositories/audit_log_repository.dart';
import 'repositories/favorite_repository.dart';
import 'repositories/chat_report_repository.dart';
import 'repositories/chat_repository.dart';
import 'repositories/claim_repository.dart';
import 'repositories/contact_repository.dart';
import 'repositories/handover_repository.dart';
import 'repositories/item_repository.dart';
import 'repositories/live_location_repository.dart';
import 'repositories/match_repository.dart';
import 'repositories/notification_repository.dart';
import 'repositories/photo_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/reference_repository.dart';
import 'repositories/report_repository.dart';
import 'repositories/role_permissions_repository.dart';
import 'repositories/saved_search_repository.dart';
import 'repositories/settings_repository.dart';
import 'repositories/stats_repository.dart';
import 'screens/auth/blocked_screen.dart';
import 'screens/shell/app_shell.dart';
import 'screens/splash/splash_screen.dart';
import 'services/auth_service.dart';
import 'services/location_service.dart';
import 'services/photo_picker.dart';
import 'services/voice_service.dart';
import 'widgets/claims_scope.dart';
import 'widgets/items_scope.dart';
import 'widgets/messages_scope.dart';
import 'widgets/reference_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  // Yalnız yerel deneme: --dart-define=USE_EMULATOR=true (docs/test-rules.md).
  if (const bool.fromEnvironment('USE_EMULATOR')) {
    await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  /// İşlem günlüğüne yazılacak oturum sahibi.
  static AuditActor _actor(BuildContext c) =>
      () => c.read<AuthProvider>().profile;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(AuthService())),
        ChangeNotifierProvider(
          create: (c) =>
              ReferenceProvider(FirestoreReferenceRepository(_actor(c))),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(FirestoreSettingsRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              RolePermissionsProvider(FirestoreRolePermissionsRepository()),
        ),
        ChangeNotifierProvider(
          create: (c) => ItemsProvider(
            FirestoreItemRepository(_actor(c)),
            settings: () => c.read<SettingsProvider>().value,
          ),
        ),
        ChangeNotifierProvider(
          create: (c) => ReportsProvider(FirestoreReportRepository(_actor(c))),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              ChatReportsProvider(FirestoreChatReportRepository(_actor(c))),
        ),
        ChangeNotifierProvider(
          create: (_) => PhotoProvider(
            FirestorePhotoRepository(),
            ImagePickerPhotoPicker(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => LocationProvider(const GeolocatorLocationService()),
        ),
        ChangeNotifierProvider(
          create: (_) => LiveShareProvider(
            FirestoreLiveLocationRepository(),
            const GeolocatorLocationService(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => SavedSearchProvider(FirestoreSavedSearchRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) => FavoritesProvider(FirestoreFavoriteRepository()),
        ),
        Provider<AccountRepository>(create: (_) => FirebaseAccountRepository()),
        Provider<AdminUserRepository>(
          create: (_) => FirestoreAdminUserRepository(),
        ),
        Provider<AuditLogRepository>(
          create: (_) => FirestoreAuditLogRepository(),
        ),
        Provider<StatsRepository>(create: (_) => FirestoreStatsRepository()),
        Provider<ContactRepository?>(
          create: (_) => FirestoreContactRepository(),
        ),
        Provider<ProfileRepository>(
          create: (_) => FirestoreProfileRepository(),
        ),
        Provider<VoiceRecorder>(create: (_) => RecordVoiceRecorder()),
        ChangeNotifierProvider<VoicePlayer>(create: (_) => AudioVoicePlayer()),
        ChangeNotifierProvider(
          create: (_) => MessagesProvider(FirestoreChatRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              NotificationsProvider(FirestoreNotificationRepository()),
        ),
        ChangeNotifierProvider(
          create: (c) => ClaimsProvider(
            FirestoreClaimRepository(_actor(c)),
            FirestoreMatchRepository(_actor(c)),
            FirestoreHandoverRepository(_actor(c)),
            settings: () => c.read<SettingsProvider>().value,
          ),
        ),
      ],
      child: MaterialApp(
        title: 'Bulan Var',
        debugShowCheckedModeBanner: false,
        // Uygulama yalnız Türkçedir (docs/02 §6): takvim ve sistem metinleri de.
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        // Şartname: uygulama her zaman beyaz zeminli açık temadadır (visual-design §5.7).
        themeMode: ThemeMode.light,
        home: const StartupGate(),
      ),
    );
  }
}

/// Önce açılış ekranını gösterir; dolum bitince [AuthGate]'e geçer (bir kez).
class StartupGate extends StatefulWidget {
  const StartupGate({
    super.key,
    this.homeBuilder = _defaultHome,
    this.splashDuration = const Duration(seconds: 2),
  });

  /// Testlerde Firebase'siz bir ana ekran vermek için.
  final WidgetBuilder homeBuilder;
  final Duration splashDuration;

  static Widget _defaultHome(BuildContext context) => const AuthGate();

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  bool _splashDone = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: _splashDone
          ? KeyedSubtree(
              key: const ValueKey('home'),
              child: widget.homeBuilder(context),
            )
          : SplashScreen(
              key: const ValueKey('splash'),
              duration: widget.splashDuration,
              onFinished: () => setState(() => _splashDone = true),
            ),
    );
  }
}

/// Oturum durumuna göre ekranı seçer: yükleniyor / engelli / kabuk.
/// Oturum yoksa **misafir** olarak kabuk açılır (giriş zorunlu değildir);
/// giriş ekranı yalnız kullanıcı isteyince açılır. Şartname: `docs/prompts/guest-access.md`.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _wasSignedIn = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final signedIn = context.watch<AuthProvider>().isSignedIn;
    if (signedIn && !_wasSignedIn) {
      // Misafirken açılan giriş/kayıt rotalarını kapat; kabuk görünür kalsın.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      });
    }
    _wasSignedIn = signedIn;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    // Kayıt sırasında kimlik oluşur oluşmaz oturum açılır, profil biraz sonra yazılır;
    // bu sürede "Profil bulunamadı" göstermemek için yükleniyor gösterilir.
    if (auth.initializing ||
        (auth.isSignedIn && auth.profile == null && auth.busy)) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (auth.profile?.isBlocked == true) return const BlockedScreen();
    // Misafir ve oturumlu kullanıcı aynı ağaç yapısını paylaşır: kapsamların
    // durumu giriş/çıkışta korunur, yalnız akışlar yeniden kurulur.
    return const ReferenceScope(
      child: ItemsScope(
        child: ClaimsScope(child: MessagesScope(child: AppShell())),
      ),
    );
  }
}
