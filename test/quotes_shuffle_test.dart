import 'dart:math';
import 'package:endriam/data/models/models.dart';
import 'package:endriam/state/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Shuffle History Stack walks back accurately and disables Prev at start', () {
    final sampleQuotes = List.generate(
      10,
      (i) => QuoteItem(id: 'q_${i + 1}', tradition: 'Test', en: 'EN $i', si: 'SI $i'),
    );

    final container = ProviderContainer(
      overrides: [
        quotesProvider.overrideWith(
          (ref) => QuotesNotifier(ref, rng: Random(42), initialQuotes: sampleQuotes),
        ),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(quotesProvider.notifier);
    expect(container.read(quotesProvider).canGoPrev, isFalse);

    final firstId = container.read(quotesProvider).current!.id;
    notifier.nextQuote();
    final secondId = container.read(quotesProvider).current!.id;
    expect(secondId, isNot(equals(firstId)));
    expect(container.read(quotesProvider).canGoPrev, isTrue);

    notifier.nextQuote();
    final thirdId = container.read(quotesProvider).current!.id;
    expect(thirdId, isNot(equals(secondId)));

    // Backtrack exactly to secondId, then firstId
    notifier.prevQuote();
    expect(container.read(quotesProvider).current!.id, equals(secondId));

    notifier.prevQuote();
    expect(container.read(quotesProvider).current!.id, equals(firstId));
    expect(container.read(quotesProvider).canGoPrev, isFalse);

    // Walking forward again revisits secondId before drawing a new random quote
    notifier.nextQuote();
    expect(container.read(quotesProvider).current!.id, equals(secondId));
  });
}
