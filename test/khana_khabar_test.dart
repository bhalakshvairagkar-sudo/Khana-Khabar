import 'package:flutter_test/flutter_test.dart';
import 'package:khana_khabar/main.dart';

void main() {
  group('Bolke Hisaab — KhataSchemaValidator', () {
    test('parses valid sale and expense JSON and flags missing amount', () {
      const rawJson = '''
      [
        {
          "type": "sale",
          "item_name": "Misal Pav",
          "quantity": 40,
          "unit": "plate",
          "amount": 2400,
          "date": "2026-12-05",
          "note": ""
        },
        {
          "type": "expense",
          "item_name": "Pyaaz",
          "quantity": 5,
          "unit": "kg",
          "amount": null,
          "date": "2026-12-05",
          "note": "Price per kg not mentioned"
        }
      ]
      ''';

      final menu = [
        MenuItemModel(
          id: 'dish-1',
          vendorId: 'v-1',
          name: 'Misal Pav',
          price: 60,
          availability: MenuAvailability.available,
          updatedAt: null,
        ),
      ];

      final entries = KhataSchemaValidator.parseAndValidate(
        rawJson,
        originalTranscript: 'Aaj 40 misal 2400 mein bike. 5 kg pyaaz liya.',
        menu: menu,
      );

      expect(entries.length, 2);

      // First entry: valid sale linked to menu dish
      expect(entries[0].type, 'sale');
      expect(entries[0].dishId, 'dish-1');
      expect(entries[0].isBlockingValid, isTrue);
      expect(entries[0].validationWarnings, isEmpty);
      expect(
        entries[0].originalTranscript,
        'Aaj 40 misal 2400 mein bike. 5 kg pyaaz liya.',
      );

      // Second entry: missing amount must be flagged and block saving
      expect(entries[1].type, 'expense');
      expect(entries[1].isBlockingValid, isFalse);
      expect(entries[1].validationWarnings, isNotEmpty);

      for (final e in entries) {
        e.dispose();
      }
    });
  });

  group('AI Business Advisor — AdvisorMetricsEngine', () {
    test('computes deterministic metrics and builds Raju story offline summary', () {
      final vendor = VendorModel(
        id: 'v-1',
        ownerId: 'u-1',
        name: 'Ramesh Chaat Corner',
        category: 'chaat',
        address: 'MG Road',
        isOpen: true,
        isSampleData: false,
      );

      final sales = [
        {'dish': 'Misal Pav', 'quantity': 30, 'amount': 1800, 'date': '2026-12-04'},
        {'dish': 'Vada Pav', 'quantity': 40, 'amount': 800, 'date': '2026-12-05'},
        {'dish': 'Misal Pav', 'quantity': 20, 'amount': 1200, 'date': '2026-12-05'},
      ];
      final expenses = [
        {'item': 'Cooking Oil', 'quantity': 5, 'unit': 'litre', 'amount': 750, 'date': '2026-12-05'},
        {'item': 'Onions', 'quantity': 5, 'unit': 'kg', 'amount': 250, 'date': '2026-12-05'},
      ];

      final metrics = AdvisorMetricsEngine.compute(
        vendor: vendor,
        salesRows: sales,
        expenseRows: expenses,
        menu: const [],
        ratings: const [],
      );

      expect(metrics.totalSalesAmount, 3800);
      expect(metrics.totalExpensesAmount, 1000);
      expect(metrics.grossCashFlow, 2800);
      expect(metrics.topDishByRevenue, 'Misal Pav');
      expect(metrics.topDishRevenue, 3000);
      expect(metrics.biggestExpenseItem, 'Cooking Oil');
      expect(metrics.biggestExpenseSharePct, 75.0);
      expect(metrics.activeDaysCount, 2);
      expect(metrics.sufficiency, DataSufficiency.low);

      final summary = AdvisorMetricsEngine.buildOfflineSummary(
        vendor: vendor,
        m: metrics,
        isHindi: false,
      );
      expect(summary.isLiveGemini, isFalse);
      expect(summary.rajuExampleStory.toLowerCase(), contains('raju'));
      expect(summary.measuredFacts.join(' '), contains('3800'));
    });
  });

  group('Tomorrow Demand Predictor — DemandPredictorEngine', () {
    test('uses weighted comparable weekdays and ignores missing days', () {
      // Target tomorrow: Sunday 2026-12-06
      final targetSunday = DateTime(2026, 12, 6);
      // Past 3 Sundays (most recent first: 2026-11-29=60, 2026-11-22=50, 2026-11-15=40)
      // Weighted avg = (60*3 + 50*2 + 40*1) / 6 = (180 + 100 + 40) / 6 = 320 / 6 = 53.33 -> 53
      final sales = [
        {'dish': 'Misal Pav', 'quantity': 60, 'amount': 3600, 'date': '2026-11-29'},
        {'dish': 'Misal Pav', 'quantity': 50, 'amount': 3000, 'date': '2026-11-22'},
        {'dish': 'Misal Pav', 'quantity': 40, 'amount': 2400, 'date': '2026-11-15'},
        {'dish': 'Misal Pav', 'quantity': 25, 'amount': 1500, 'date': '2026-12-03'}, // Thursday
      ];

      final forecast = DemandPredictorEngine.computeForecast(
        confirmedSales: sales,
        vendorIsSample: false,
        targetDate: targetSunday,
      );

      expect(forecast.forecastDate, '2026-12-06');
      expect(forecast.modelVersion, DemandPredictorEngine.currentModelVersion);
      expect(forecast.totalReportedDays, 4);
      expect(forecast.dishes.length, 1);

      final misal = forecast.dishes.first;
      expect(misal.predictedQuantity, 53);
      expect(misal.comparableDaysCount, 3);
      expect(misal.confidence, ForecastConfidence.medium);
      expect(misal.lastSameWeekdayQty, 60);
    });

    test('labels demo sample history clearly', () {
      final sampleRows = DemandPredictorEngine.buildLabelledSampleHistory(
        menu: const [],
        referenceDate: DateTime(2026, 12, 5),
      );
      final forecast = DemandPredictorEngine.computeForecast(
        confirmedSales: sampleRows,
        vendorIsSample: false,
        targetDate: DateTime(2026, 12, 6),
      );

      expect(forecast.isSampleData, isTrue);
      expect(forecast.dishes.length, 3);
      expect(forecast.overallConfidence, ForecastConfidence.medium);
    });
  });

  group('Gemini Key Validation', () {
    test('accepts both AIza and new AQ. Google AI Studio key prefixes', () {
      runtimeGeminiKeyNotifier.value = '';
      expect(GeminiService.hasValidKey, isFalse);

      runtimeGeminiKeyNotifier.value = 'AIzaSyDummyTestKey1234567890';
      expect(GeminiService.hasValidKey, isTrue);

      runtimeGeminiKeyNotifier.value = 'AQ.Ab8RN6DummyTestKey1234567890';
      expect(GeminiService.hasValidKey, isTrue);

      runtimeGeminiKeyNotifier.value = '';
    });
  });
}
