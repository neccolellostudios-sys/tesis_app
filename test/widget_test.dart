import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tesis_app/services/supabase_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    const MethodChannel channel = MethodChannel('plugins.flutter.io/shared_preferences');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      if (methodCall.method == 'getAll') {
        return <String, dynamic>{};
      }
      return null;
    });
  });

  test('SupabaseService initialization and compilation test', () async {
    // Initialize Supabase with default storage (which now uses the mocked SharedPreferences channel)
    await Supabase.initialize(
      url: 'https://fgmqxzbcpkbuowvwgwzs.supabase.co',
      publishableKey: 'sb_publishable_C7-wQal9wHGMVhmp5uVzAw_4GyDjN6m',
    );

    final service = SupabaseService();
    expect(service, isNotNull);

    // Clean up Supabase client
    Supabase.instance.client.dispose();
  });
}
