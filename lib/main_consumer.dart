import 'package:worli_dairy/shared/widgets/consumer_login_view.dart';

import 'core/theme/app_theme.dart';
import 'features/consumer/views/consumer_shell.dart';
import 'shared/app_shell.dart';
import 'shared/auth_gate.dart';

Future<void> main() => bootApp(
      title: 'Worli Dairy',
      theme: AppTheme.consumer(),
      home: AuthGate(
          role: 'consumer',
          login: const ConsumerLoginView(title: 'Worli Dairy'),
          home: () => const ConsumerShell()),
    );
