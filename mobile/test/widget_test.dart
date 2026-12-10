import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "package:cropdoc/main.dart";
import "package:cropdoc/models/scan_result.dart";
import "package:cropdoc/screens/result_screen.dart";

void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1080, 2400);
    view.devicePixelRatio = 1.0;
  });

  testWidgets("CropDocApp renders HomeScreen with all actions",
      (WidgetTester tester) async {
    await tester.pumpWidget(const CropDocApp());

    expect(find.text("CropDoc"), findsOneWidget);
    expect(find.text("Scan Plant"), findsOneWidget);
    expect(find.text("Upload from Gallery"), findsOneWidget);
    expect(find.text("My History"), findsOneWidget);
    expect(find.text("Crop Guide"), findsOneWidget);
  });

  testWidgets("Scan Plant opens camera screen with capture options",
      (WidgetTester tester) async {
    await tester.pumpWidget(const CropDocApp());

    await tester.tap(find.text("Scan Plant"));
    await tester.pumpAndSettle();

    expect(find.text("Take Photo"), findsOneWidget);
    expect(find.text("Choose from Gallery"), findsOneWidget);
    expect(find.textContaining("clear photo"), findsOneWidget);
  });

  testWidgets("Crop Guide lists crops and diseases",
      (WidgetTester tester) async {
    await tester.pumpWidget(const CropDocApp());

    await tester.tap(find.text("Crop Guide"));
    await tester.pumpAndSettle();

    expect(find.text("Apple"), findsOneWidget);
    expect(find.text("Apple scab"), findsOneWidget);

    await tester.scrollUntilVisible(find.text("Tomato"), 300);
    await tester.pumpAndSettle();

    expect(find.text("Tomato"), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -800));
    await tester.pumpAndSettle();
    expect(find.text("Late blight"), findsWidgets);
  });

  testWidgets("Unsure result shows I'm not sure + disclaimer",
      (WidgetTester tester) async {
    final result = ScanResult(
      scanId: "test-unsure",
      unsure: true,
      predictions: [Prediction(label: "Unknown", confidence: 0.42)],
      modelVersion: "test",
      timestamp: DateTime(2026),
    );
    await tester.pumpWidget(
      MaterialApp(home: ResultScreen(result: result)),
    );

    expect(find.text("I'm not sure"), findsOneWidget);
    expect(find.textContaining("AI-assisted suggestion"), findsOneWidget);
    expect(find.text("Save"), findsOneWidget);
    expect(find.text("Share PDF"), findsOneWidget);
  });

  testWidgets("Confident result shows disease + confidence",
      (WidgetTester tester) async {
    final result = ScanResult(
      scanId: "test-confident",
      unsure: false,
      predictions: [
        Prediction(label: "Tomato___Late_blight", confidence: 0.91),
        Prediction(label: "Tomato___Early_blight", confidence: 0.05),
      ],
      modelVersion: "test",
      timestamp: DateTime(2026),
    );
    await tester.pumpWidget(
      MaterialApp(home: ResultScreen(result: result)),
    );

    expect(find.text("Tomato — Late blight"), findsOneWidget);
    expect(find.text("91.0%"), findsOneWidget);
    expect(find.textContaining("Could also be"), findsOneWidget);
  });
}
