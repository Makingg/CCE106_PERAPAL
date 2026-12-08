import 'package:material_ui/material_ui.dart';

// Bottom sheet for selecting a currency by code or display name.
class CurrencySelectorSheet extends StatefulWidget {
  const CurrencySelectorSheet({super.key, required this.currencies, required this.selected});

  final Map<String, String> currencies;
  final String selected;

  @override
  State<CurrencySelectorSheet> createState() => _CurrencySelectorSheetState();
}

class _CurrencySelectorSheetState extends State<CurrencySelectorSheet> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final entries = widget.currencies.entries.where((entry) {
      return entry.key.toLowerCase().contains(query) || entry.value.toLowerCase().contains(query);
    }).toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(children: <Widget>[
          const SizedBox(height: 8),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search currency',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: entries.isEmpty
                ? const Center(child: Text('No currencies found'))
                : ListView.separated(
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return ListTile(
                        selected: entry.key == widget.selected,
                        title: Text(entry.key),
                        subtitle: Text(entry.value),
                        trailing: entry.key == widget.selected ? const Icon(Icons.check) : null,
                        onTap: () => Navigator.of(context).pop(entry.key),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}
