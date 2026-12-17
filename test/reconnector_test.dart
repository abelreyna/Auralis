import 'package:auralis/services/reconnector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late int retries;
  late int givenUp;
  late Reconnector reconnector;

  setUp(() {
    retries = 0;
    givenUp = 0;
    reconnector = Reconnector(retry: () => retries++, giveUp: () => givenUp++);
  });

  tearDown(() => reconnector.reset());

  // testWidgets da un reloj que se puede adelantar.
  void timed(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        await body(tester);
        reconnector.reset();
      });

  timed('si la emisora nunca sonó, no insiste', (tester) async {
    reconnector.failed();
    expect(reconnector.isActive, isFalse);
    await tester.pump(const Duration(minutes: 1));
    expect(retries, 0);
  });

  timed('si se corta, vuelve a conectar', (tester) async {
    reconnector.playing();
    reconnector.failed();
    // El mismo corte avisado dos veces cuenta una sola.
    reconnector.failed();
    expect(reconnector.isActive, isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(retries, 1);
    reconnector.failed();
    await tester.pump(const Duration(seconds: 1));
    expect(retries, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(retries, 2);

    reconnector.playing();
    expect(reconnector.isActive, isFalse);
    await tester.pump(const Duration(minutes: 10));
    expect(retries, 2);
  });

  timed('sin audio por varios segundos, también reconecta', (tester) async {
    reconnector.playing();
    reconnector.stalled();
    await tester.pump(const Duration(seconds: 5));
    reconnector.playing();
    await tester.pump(const Duration(seconds: 20));
    expect(reconnector.isActive, isFalse);

    reconnector.stalled();
    await tester.pump(Reconnector.stallLimit);
    expect(reconnector.isActive, isTrue);
  });

  timed('se rinde después de unos cinco minutos', (tester) async {
    reconnector.playing();
    for (final seconds in Reconnector.delaysInSeconds) {
      reconnector.failed();
      await tester.pump(Duration(seconds: seconds));
    }
    expect(retries, Reconnector.delaysInSeconds.length);
    expect(givenUp, 0);
    reconnector.failed();
    expect(givenUp, 1);
    expect(reconnector.isActive, isFalse);
  });

  timed('al detener no vuelve a conectar', (tester) async {
    reconnector.playing();
    reconnector.failed();
    reconnector.reset();
    await tester.pump(const Duration(minutes: 1));
    expect(retries, 0);
  });
}
