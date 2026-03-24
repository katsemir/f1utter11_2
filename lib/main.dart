import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/network/dio_client.dart';
import 'core/session/inactivity_service.dart';
import 'features/auth/presentation/controllers/auth_controller.dart';
import 'router/app_router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  late final AuthController authController;
  final services = AppServices.create(
    onSessionExpired: () async => authController.handleSessionExpired(),
  );

  authController = AuthController(
    repository: services.repository,
    storage: services.storage,
    inactivityService: InactivityService(),
  );

  runApp(MyApp(authController: authController));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, required this.authController});

  final AuthController authController;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _appRouter = AppRouter(widget.authController);
    widget.authController.bootstrap();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: widget.authController,
      child: Consumer<AuthController>(
        builder: (context, auth, _) {
          return Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => auth.registerActivity(),
            onPointerMove: (_) => auth.registerActivity(),
            child: MaterialApp.router(
              title: 'JWT Auth Demo',
              theme: ThemeData(
                colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
                useMaterial3: true,
                inputDecorationTheme: const InputDecorationTheme(
                  border: OutlineInputBorder(),
                ),
              ),
              routerConfig: _appRouter.router,
            ),
          );
        },
      ),
    );
  }
}
