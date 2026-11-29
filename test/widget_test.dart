import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nfc_business_card_studio/main.dart';

void main() {
  testWidgets('app starts and shows business card studio', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const NFCStudioApp());
    await tester.pumpAndSettle();
    expect(find.text('NFC BUSINESS CARD'), findsOneWidget);
  });
}
