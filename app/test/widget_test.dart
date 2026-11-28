import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:railbite_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await tester.pumpWidget(const RailbiteApp());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('Railbite app shows account type choices when unauthenticated',
      (tester) async {
    await _pumpApp(tester);

    expect(find.text('Hành khách'), findsOneWidget);
    expect(find.text('Quán / Giao hàng'), findsOneWidget);
  });

  testWidgets('Passenger choice opens Google login page', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Hành khách'));
    await tester.pumpAndSettle();

    expect(find.text('Đăng nhập với Google'), findsOneWidget);
  });

  testWidgets('Staff choice opens email and password login page',
      (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Quán / Giao hàng'));
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Mật khẩu'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);
  });
}
