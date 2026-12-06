import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/ornate_headers.dart';
import '../../core/widgets/pattern_painters.dart';

/// Diyanet İşleri Başkanlığı esaslarına uygun saf çevrimdışı Zekât & Fitre Hesaplayıcı:
/// - Altın nisabı: 80,18 gram (24 ayar)
/// - Zekât oranı: %2,5 (1/40)
/// - Altın, döviz, nakit, ticaret malı toplamından kısa vadeli borçlar düşülür.
class ZakatCalculationResult {
  const ZakatCalculationResult({
    required this.totalAssets,
    required this.netAssets,
    required this.nisabThreshold,
    required this.isZakatRequired,
    required this.zakatDue,
    required this.totalFitre,
  });

  final double totalAssets;
  final double netAssets;
  final double nisabThreshold;
  final bool isZakatRequired;
  final double zakatDue;
  final double totalFitre;

  static const double diyanetGoldNisabGrams = 80.18;

  static ZakatCalculationResult calculate({
    required double cashTl,
    required double forexTl,
    required double goldGrams,
    required double goldGramPriceTl,
    required double tradeGoodsTl,
    required double debtsTl,
    required int familyMembers,
    required double fitrePerPersonTl,
  }) {
    final double goldValue =
        mathMaxZero(goldGrams) * mathMaxZero(goldGramPriceTl);
    final double totalAssets = mathMaxZero(cashTl) +
        mathMaxZero(forexTl) +
        goldValue +
        mathMaxZero(tradeGoodsTl);
    final double netAssets = mathMaxZero(totalAssets - mathMaxZero(debtsTl));
    final double nisab = diyanetGoldNisabGrams * mathMaxZero(goldGramPriceTl);
    final bool required = nisab > 0 && netAssets >= nisab;
    final double zakat = required ? netAssets * 0.025 : 0.0;
    final double fitre =
        (familyMembers < 0 ? 0 : familyMembers) * mathMaxZero(fitrePerPersonTl);

    return ZakatCalculationResult(
      totalAssets: totalAssets,
      netAssets: netAssets,
      nisabThreshold: nisab,
      isZakatRequired: required,
      zakatDue: zakat,
      totalFitre: fitre,
    );
  }

  static double mathMaxZero(double v) => v.isFinite && v > 0 ? v : 0.0;
}

class ZakatCalculatorScreen extends StatefulWidget {
  const ZakatCalculatorScreen({super.key});

  @override
  State<ZakatCalculatorScreen> createState() => _ZakatCalculatorScreenState();
}

class _ZakatCalculatorScreenState extends State<ZakatCalculatorScreen> {
  final TextEditingController _cashCtrl = TextEditingController(text: '0');
  final TextEditingController _forexCtrl = TextEditingController(text: '0');
  final TextEditingController _goldGramsCtrl = TextEditingController(text: '0');
  final TextEditingController _goldPriceCtrl =
      TextEditingController(text: '3500');
  final TextEditingController _tradeCtrl = TextEditingController(text: '0');
  final TextEditingController _debtsCtrl = TextEditingController(text: '0');
  final TextEditingController _familyCtrl = TextEditingController(text: '1');
  final TextEditingController _fitreCtrl = TextEditingController(text: '180');

  double _p(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.')) ?? 0.0;

  @override
  void dispose() {
    _cashCtrl.dispose();
    _forexCtrl.dispose();
    _goldGramsCtrl.dispose();
    _goldPriceCtrl.dispose();
    _tradeCtrl.dispose();
    _debtsCtrl.dispose();
    _familyCtrl.dispose();
    _fitreCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ZakatCalculationResult result = ZakatCalculationResult.calculate(
      cashTl: _p(_cashCtrl),
      forexTl: _p(_forexCtrl),
      goldGrams: _p(_goldGramsCtrl),
      goldGramPriceTl: _p(_goldPriceCtrl),
      tradeGoodsTl: _p(_tradeCtrl),
      debtsTl: _p(_debtsCtrl),
      familyMembers: int.tryParse(_familyCtrl.text.trim()) ?? 1,
      fitrePerPersonTl: _p(_fitreCtrl),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Zekât & Fitre Hesaplayıcı')),
      body: ListView(
        key: const ValueKey<String>('zakat_calculator_list'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          const SemseBrassHeader(
            title: 'Diyanet Esaslı Zekât Hesabı',
            subtitle: 'Altın nisabı 80,18 gr • Zekât oranı %2,5 (1/40)',
          ),
          const SizedBox(height: 14),
          TezhipFrameBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  result.isZakatRequired
                      ? 'Zekât Nisabına Ulaşıldı'
                      : 'Nisap Sınırının Altında',
                  key: const ValueKey<String>('zakat_status_label'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: result.isZakatRequired
                        ? AppColors.seljukTeal
                        : AppColors.dawnCopper,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Ödenecek Zekât: ${result.zakatDue.toStringAsFixed(2)} TL',
                  key: const ValueKey<String>('zakat_due_text'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Net Varlık: ${result.netAssets.toStringAsFixed(0)} TL • Nisap: ${result.nisabThreshold.toStringAsFixed(0)} TL',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                const Divider(height: 16),
                Text(
                  'Toplam Fitre: ${result.totalFitre.toStringAsFixed(2)} TL',
                  key: const ValueKey<String>('fitre_due_text'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.dawnCopper,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _numField('Nakit (TL)', _cashCtrl, 'zakat_cash_field'),
          _numField('Döviz Karşılığı (TL)', _forexCtrl, 'zakat_forex_field'),
          _numField('Altın (Gram)', _goldGramsCtrl, 'zakat_gold_grams_field'),
          _numField(
            'Güncel 1 Gr Altın Fiyatı (TL)',
            _goldPriceCtrl,
            'zakat_gold_price_field',
          ),
          _numField('Ticaret Malı (TL)', _tradeCtrl, 'zakat_trade_field'),
          _numField('Vadesi Gelen Borçlar (TL)', _debtsCtrl, 'zakat_debt_field'),
          const Divider(height: 22),
          Row(
            children: [
              Expanded(
                child: _numField(
                  'Hane Kişi Sayısı',
                  _familyCtrl,
                  'fitre_family_field',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _numField(
                  'Kişi Başı Fitre (TL)',
                  _fitreCtrl,
                  'fitre_unit_field',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _numField(String label, TextEditingController ctrl, String keyName) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        key: ValueKey<String>(keyName),
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          isDense: true,
          labelText: label,
        ),
      ),
    );
  }
}
