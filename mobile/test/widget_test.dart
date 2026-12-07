import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/app.dart';
import 'package:tandem/core/di/app_dependencies.dart';
import 'package:tandem/core/di/app_providers.dart';
import 'package:tandem/core/storage/token_storage.dart';

void main() {
  testWidgets('Tandem app boots successfully', (tester) async {
    final dependencies = AppDependencies(tokenStorage: InMemoryTokenStorage());
    addTearDown(dependencies.dispose);

    await tester.pumpWidget(
      AppProviders(dependencies: dependencies, child: const TandemApp()),
    );

    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
