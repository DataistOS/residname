// test/widget_test.dart
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:residname/main.dart';

void main() {
  setUpAll(() {
    dotenv.loadFromString(
      envString: '''
UPUPA_URL=http://127.0.0.1:8090
UPUPA_TOKEN=
''',
      isOptional: true,
    );
  });

  testWidgets('Residname main screen renders smoke test', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ResidnameApp());
    await tester.pump();

    expect(find.text('ثبت فاکتور'), findsOneWidget);
    expect(find.text('اسکن بارکد...'), findsOneWidget);
  });
}
