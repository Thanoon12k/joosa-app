import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:joosa/main.dart';
import 'package:joosa/core/config/env.dart';
import 'package:joosa/core/data/backend.dart';
import 'package:joosa/core/data/demo_data_source.dart';
import 'package:joosa/features/auth/controllers/auth_controller.dart';
import 'package:joosa/features/receipts/controllers/receipt_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Runs the whole app on the demo data (no Supabase configured in tests).
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(Get.reset);

  /// Lets page transitions and the demo backend's latency finish (the
  /// spinners never settle, so pumpAndSettle can't be used).
  Future<void> frames(WidgetTester tester, [int n = 10]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> boot(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await registerDependencies(demoOnly: true);
    await tester.pumpWidget(const JoosaApp());
    await tester.pump(); // splash → bootstrap
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('starts on the login screen when no session exists', (tester) async {
    await boot(tester);
    expect(find.text(Env.playPreview ? 'معاينة تجريبية' : 'تسجيل الدخول'), findsOneWidget);
    expect(find.text('مدير المولدة'), findsOneWidget);
  });

  testWidgets('public preview cannot sign into a remote backend or see cached receipts', (tester) async {
    const priorPending = '[{"local_id":"synthetic-pending","generator_id":1,"input":{"subscriber_id":1,"worker_id":null,"year":2026,"month":12,"amber_price":1000,"amount_paid":1000,"notes":"synthetic"},"subscriber_name":"Synthetic prior user","subscriber_circuit":"A-01","created_at":"2026-12-29T00:00:00Z"}]';
    SharedPreferences.setMockInitialValues({
      'pending_receipts_v1': priorPending,
      'cache_v1_profile': '{"generator_id":1}',
    });
    await boot(tester);
    expect(Get.find<Backend>().hasRemote, isFalse);
    if (Env.playPreview) {
      expect(Backend(remote: DemoDataSource()).hasRemote, isFalse);
      expect(Env.hasSupabase, isFalse);
      expect(Env.supabaseUrl, isEmpty);
      expect(Env.supabaseKey, isEmpty);
      expect(find.text('سياسة الخصوصية'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
    }
    await tester.tap(find.textContaining('جرّب التطبيق كمدير'));
    await frames(tester);
    expect(Get.find<ReceiptController>().pending, isEmpty);
    final auth = Get.find<AuthController>();
    await auth.logout();
    await frames(tester);
    final prefs = await SharedPreferences.getInstance();
    // A preview must not silently delete prior private deployment data.
    expect(prefs.getString('cache_v1_profile'), '{"generator_id":1}');
    expect(prefs.getString('pending_receipts_v1'), priorPending);
  });

  testWidgets('demo manager reaches the dashboard and every tab', (tester) async {
    await boot(tester);
    await tester.tap(find.textContaining('جرّب التطبيق كمدير'));
    await frames(tester);
    expect(find.text('مولدة الكرخ'), findsWidgets);
    expect(find.text('المحصّل'), findsWidgets);
    expect(find.text('آخر الإيصالات'), findsOneWidget);

    await tester.tap(find.text('المشتركون').last);
    await frames(tester, 6);
    expect(find.text('أحمد علي محمد'), findsWidgets);

    await tester.tap(find.text('الإيصالات').last);
    await frames(tester, 6);
    expect(find.text('كل الأشهر'), findsOneWidget);

    await tester.tap(find.text('الميزانيات').last);
    await frames(tester, 6);
    expect(find.text('الميزانيات الشهرية'), findsOneWidget);
  });

  testWidgets('demo worker cannot see manager-only actions', (tester) async {
    await boot(tester);
    await tester.tap(find.text('عامل الجباية'));
    await tester.pump();
    await tester.tap(find.textContaining('جرّب التطبيق كعامل'));
    await frames(tester);
    expect(find.text('خالد محمد الجبوري'), findsWidgets);
    // Workers get "reports" instead of "add budget" in the quick actions.
    expect(find.text('ميزانية'), findsNothing);
    expect(find.text('التقارير'), findsOneWidget);
  });
}
