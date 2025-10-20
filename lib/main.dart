import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app_scope.dart';
import 'app/app_state.dart';
import 'app/app_theme.dart';
import 'screens/auth/sign_in_screen.dart';
import 'screens/chat/chat_screen.dart';
import 'services/chat_service.dart';
import 'services/openai_service.dart';

import 'config/api_keys.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  final prefs = await SharedPreferences.getInstance();
  final appState = AppState(prefs);
  await appState.load();
  runApp(AppBootstrap(appState: appState));
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key, required this.appState});

  final AppState appState;

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  late final SupabaseChatService _chatService;
  late final OpenAIService _openAIService;

  @override
  void initState() {
    super.initState();
    _chatService = SupabaseChatService(Supabase.instance.client);
    _openAIService = OpenAIService();
  }

  @override
  void dispose() {
    _openAIService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      notifier: widget.appState,
      child: AnimatedBuilder(
        animation: widget.appState,
        builder: (context, _) {
          return MaterialApp(
            title: 'Supabase GPT Chat',
            debugShowCheckedModeBanner: false,
            theme: buildLightTheme(),
            darkTheme: buildDarkTheme(),
            themeMode: widget.appState.themeMode,
            home: AuthGate(
              chatService: _chatService,
              openAIService: _openAIService,
            ),
          );
        },
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.chatService,
    required this.openAIService,
  });

  final SupabaseChatService chatService;
  final OpenAIService openAIService;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late StreamSubscription<AuthState> _authSubscription;
  User? _user;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final auth = Supabase.instance.client.auth;
    _user = auth.currentUser;
    _isLoading = false;
    _authSubscription = auth.onAuthStateChange.listen((event) {
      if (!mounted) return;
      setState(() {
        _user = event.session?.user;
      });
      final user = _user;
      if (user != null) {
        unawaited(_handleProfileLoad(user));
      }
    });
    if (_user != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final user = _user;
        if (user != null) {
          unawaited(_handleProfileLoad(user));
        }
      });
    }
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  void _handleAuthenticated() {
    final user = Supabase.instance.client.auth.currentUser;
    setState(() {
      _user = user;
    });
    if (user != null) {
      unawaited(_handleProfileLoad(user));
    }
  }

  Future<void> _handleProfileLoad(User user) async {
    final success = await widget.chatService.ensureProfile(user);
    if (success) {
      if (!mounted) return;
      final appState = AppStateScope.read(context);
      appState.resetRequests();
      return;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Не удалось загрузить профиль'),
          content: const Text(
            'Произошла ошибка при загрузке профиля. Выйдите и попробуйте снова позже.',
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Supabase.instance.client.auth.signOut();
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Выйти'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_user == null) {
      return SignInScreen(onAuthenticated: _handleAuthenticated);
    }
    return ChatScreen(
      chatService: widget.chatService,
      openAIService: widget.openAIService,
    );
  }
}
