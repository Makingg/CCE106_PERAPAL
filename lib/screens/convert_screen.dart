import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/converter_provider.dart';
import '../utils/validators.dart';
import '../utils/money_format.dart';
import '../widgets/currency_trend_chart.dart';
import 'currency_selector_sheet.dart';

// ConvertScreen provides live Frankfurter conversion and favorite pairs.
class ConvertScreen extends StatefulWidget {
  const ConvertScreen({super.key});

  @override
  State<ConvertScreen> createState() => _ConvertScreenState();
}

class _ConvertScreenState extends State<ConvertScreen> {
  final _amountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ConverterProvider>().initialize();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickCurrency({required bool isBase}) async {
    final provider = context.read<ConverterProvider>();
    var currencies = provider.currencies;
    if (currencies.isEmpty) {
      currencies = {for (final code in supportedCurrencies) code: code};
    }

    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CurrencySelectorSheet(
        currencies: currencies,
        selected: isBase ? provider.base : provider.target,
      ),
    );
    if (!mounted || selected == null) return;

    if (isBase) {
      await provider.setBase(selected);
    } else {
      await provider.setTarget(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ConverterProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          appBar: AppBar(title: const Text('Convert'), actions: <Widget>[
            IconButton(
              tooltip: 'Refresh rate',
              onPressed: provider.isLoading ? null : () => provider.refresh(showLoading: true),
              icon: const Icon(Icons.refresh),
            ),
          ]),
          body: provider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    if (provider.errorMessage != null)
                      Card(
                        color: Colors.orange.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(children: <Widget>[
                            const Icon(Icons.wifi_off),
                            const SizedBox(width: 10),
                            Expanded(child: Text(provider.errorMessage!)),
                          ]),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade300)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                          const Text('From'),
                          const SizedBox(height: 8),
                          Row(children: <Widget>[
                            Expanded(child: TextField(
                              controller: _amountController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              onChanged: provider.setAmount,
                              decoration: const InputDecoration(border: OutlineInputBorder(), hintText: '0.00'),
                            )),
                            const SizedBox(width: 10),
                            FilledButton(
                              onPressed: provider.rate == 0 && provider.errorMessage != null
                                  ? null
                                  : () => _pickCurrency(isBase: true),
                              child: Text(provider.base),
                            ),
                          ]),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(child: AnimatedRotation(
                      turns: 0,
                      duration: const Duration(milliseconds: 250),
                      child: IconButton.filled(
                        tooltip: 'Swap currencies',
                        onPressed: provider.swap,
                        icon: const Icon(Icons.swap_vert),
                      ),
                    )),
                    const SizedBox(height: 8),
                    Card(
                      elevation: 0,
                      color: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                          const Text('To', style: TextStyle(color: Colors.white70)),
                          const SizedBox(height: 8),
                          Row(children: <Widget>[
                            Expanded(child: Text(
                              formatMoney(provider.result),
                              style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
                            )),
                            FilledButton(
                              onPressed: () => _pickCurrency(isBase: false),
                              child: Text(provider.target),
                            ),
                          ]),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(child: Column(children: <Widget>[
                      Text(provider.rate > 0
                          ? '1 ${provider.base} = ${provider.rate.toStringAsFixed(4)} ${provider.target}'
                          : 'Rate unavailable'),
                      if (provider.updatedAt != null)
                        Text('Updated ${DateFormat.yMMMd().add_jm().format(provider.updatedAt!)}',
                            style: Theme.of(context).textTheme.labelMedium),
                    ])),
                    const SizedBox(height: 16),
                    Text('Favorite pairs', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: <Widget>[
                      for (final pair in provider.favorites)
                        ChoiceChip(
                          label: Text(pair),
                          selected: pair == '${provider.base}/${provider.target}',
                          onSelected: (_) {
                            final parts = pair.split('/');
                            if (parts.length == 2) {
                              provider.setBase(parts[0]).then((_) => provider.setTarget(parts[1]));
                            }
                          },
                        ),
                    ]),
                    const SizedBox(height: 12),
                    Text('Exchange rate history', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    CurrencyTrendChart(
                      key: ValueKey('${provider.base}_${provider.target}'),
                      base: provider.base,
                      target: provider.target,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: provider.isLoading ? null : provider.toggleFavorite,
                      icon: Icon(provider.favorites.contains('${provider.base}/${provider.target}')
                          ? Icons.star
                          : Icons.star_outline),
                      label: Text(provider.favorites.contains('${provider.base}/${provider.target}')
                          ? 'Remove current pair from favorites'
                          : '+ Add current pair to favorites'),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
