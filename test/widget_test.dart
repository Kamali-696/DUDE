import 'package:dude/app/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Dude app starts', (tester) async {
    await tester.pumpWidget(const DudeApp());

    expect(find.text('Dude'), findsOneWidget);
  });
}
