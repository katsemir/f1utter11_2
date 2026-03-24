Практична робота 11.2 Варіант 1

Що всередині

Flutter
- `lib/core/network/auth_interceptor.dart` — додає `Bearer` token і робить refresh при 401
- `lib/features/auth/data/repositories/auth_repository.dart` — всі auth/user API методи
- `lib/features/auth/presentation/controllers/auth_controller.dart` — стан сесії, bootstrap, logout, auto-login
- `lib/router/app_router.dart` — захищені маршрути

Mock server
- `mock_server/server.js` — локальний JWT backend
- `mock_server/.env.example` — змінні середовища

Як запустити backend

```bash
cd mock_server
npm install
npm run dev
```

Сервер підніметься на `http://localhost:3000`.

Тестовий користувач:
- email: `demo@example.com`
- password: `password123`


```bash
flutter pub get
flutter run
```
