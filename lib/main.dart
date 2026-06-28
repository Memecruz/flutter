import 'package:flutter/material.dart';
import 'core/api/api_client.dart';
import 'core/services/session_service.dart';
import 'features/auth/login_screen.dart';
import 'features/admin/admin_dashboard.dart';
import 'features/pos/pos_screen.dart';
import 'features/pos/shift/daily_summary_screen.dart';
import 'shared/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient().loadToken();
  await SessionService().load();
  runApp(const FrozenMeatPOS());
}

class FrozenMeatPOS extends StatelessWidget {
  const FrozenMeatPOS({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionService();

    Widget home;

    if (!session.isLoggedIn) {
      home = const LoginScreen();
    } else if (session.isAdmin) {
      home = const AdminDashboard();
    } else {
      final shift = session.shift;
      final isClosed = shift != null && shift['closed_at'] != null;
      final summary = session.shiftSummary ?? {};
      if (isClosed) {
        home = DailySummaryScreen(shiftSummary: summary);
      } else {
        home = const PosScreen();
      }
    }

    return MaterialApp(
      title: 'Frozen Meat POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: home,
    );
  }
}