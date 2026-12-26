import 'package:cartxis_app/presentation/widgets/stable_async_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'loading to content swap keeps semantics parent data clean',
    (tester) async {
      final semantics = tester.ensureSemantics();
      var loading = true;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  children: [
                    TextButton(
                      onPressed: () => setState(() => loading = false),
                      child: const Text('Finish load'),
                    ),
                    Expanded(
                      child: StableIndexedBody(
                        index: loading ? 0 : 1,
                        sizing: StackFit.expand,
                        children: [
                          ListView.builder(
                            itemCount: 3,
                            itemBuilder: (_, i) => SizedBox(
                              height: 48,
                              child: Text('skeleton $i'),
                            ),
                          ),
                          ListView.separated(
                            itemCount: 4,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (_, i) => SizedBox(
                              height: 48,
                              child: Text('product $i'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.text('skeleton 0'), findsOneWidget);

      await tester.tap(find.text('Finish load'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(tester.takeException(), isNull);
      expect(find.text('product 0'), findsOneWidget);
      semantics.dispose();
    },
  );
}
