import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vel_admin_app/main.dart';

void main() {
  testWidgets('VEL admin app shows login screen', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeProvider(true),
        child: const VelAdminApp(hasSession: false),
      ),
    );

    expect(find.text('VEL-Admin app'), findsOneWidget);
    expect(find.text('Use your approved Google account'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });
}
