import 'core/theme/app_theme.dart';
import 'features/rider/views/route_view.dart';
import 'shared/app_shell.dart';
import 'shared/auth_gate.dart';
import 'shared/phone_login_view.dart';

Future<void> main() => bootApp(
      title: 'Worli Rider',
      theme: AppTheme.rider(),
      home: AuthGate(
          role: 'rider',
          login: const PhoneLoginView(title: 'Rider Login'),
          home: () => const RouteView()),
    );
