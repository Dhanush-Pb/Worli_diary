import 'core/theme/app_theme.dart';
import 'features/consumer/views/consumer_shell.dart';
import 'shared/app_shell.dart';
import 'shared/auth_gate.dart';
import 'shared/phone_login_view.dart';

Future<void> main() => bootApp(
      title: 'Worli Dairy',
      theme: AppTheme.consumer(),
      home: AuthGate(
          role: 'consumer',
          login: const PhoneLoginView(title: 'Worli Dairy'),
          home: () => const ConsumerShell()),
    );
