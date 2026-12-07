import 'core/theme/app_theme.dart';
import 'features/admin/views/admin_login_view.dart';
import 'features/admin/views/admin_shell.dart';
import 'shared/app_shell.dart';
import 'shared/auth_gate.dart';

Future<void> main() => bootApp(
      title: 'Worli Admin',
      theme: AppTheme.admin(),
      home: AuthGate(role: 'admin', login: const AdminLoginView(), home: () => const AdminShell()),
    );
