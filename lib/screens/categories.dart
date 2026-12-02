import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  void _open(BuildContext context, [Category? c]) => Navigator.push(
      context, MaterialPageRoute<void>(builder: (_) => CategoryForm(category: c)));

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Categorie e budget')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(context),
        icon: const Icon(Icons.add),
        label: const Text('Categoria'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          for (final c in store.categories)
            ListTile(
              leading: CategoryAvatar(c),
              title: Text(c.name),
              subtitle: Text(c.budgetCents == null
                  ? 'Nessun budget'
                  : 'Budget ${euro(c.budgetCents!)} al mese'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(context, c),
            ),
        ],
      ),
    );
  }
}

class CategoryForm extends StatefulWidget {
  const CategoryForm({super.key, this.category});
  final Category? category;

  @override
  State<CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<CategoryForm> {
  late final Category? _old = widget.category;
  late final _name = TextEditingController(text: _old?.name ?? '');
  late final _budget = TextEditingController(
      text: _old?.budgetCents == null ? '' : amountInput(_old!.budgetCents!));
  late String _icon = _old?.icon ?? 'other';
  late int _slot = _old?.colorSlot ?? 0;

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = StoreScope.read(context);
    final name = _name.text.trim();
    final raw = _budget.text.trim();
    final budget = raw.isEmpty ? null : parseAmount(raw);
    final clash = store.categories
        .any((c) => c.id != _old?.id && c.name.toLowerCase() == name.toLowerCase());
    final error = name.isEmpty
        ? 'Inserisci un nome'
        : clash
            ? 'Esiste già una categoria con questo nome'
            : raw.isNotEmpty && budget == null
                ? 'Il budget non è un importo valido'
                : null;
    if (error != null) {
      toast(context, error);
      return;
    }
    final nav = Navigator.of(context);
    await store.saveCategory(Category(
      id: _old?.id ?? newId(),
      name: name,
      icon: _icon,
      colorSlot: _slot,
      budgetCents: budget,
      position: _old?.position ?? store.categories.length,
    ));
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final v = Viz.of(context);
    final old = _old;
    return Scaffold(
      appBar: AppBar(
        title: Text(old == null ? 'Nuova categoria' : 'Modifica categoria'),
        actions: [
          if (old != null && old.id != otherCategoryId)
            IconButton(
              tooltip: 'Elimina',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final nav = Navigator.of(context);
                final n = store.expenses.where((e) => e.categoryId == old.id).length;
                final ok = await confirm(
                    context,
                    'Eliminare "${old.name}"?',
                    n == 0 ? 'Nessuna spesa la usa.' : 'Le sue $n spese passeranno ad "Altro".',
                    'Elimina');
                if (!ok) return;
                await store.deleteCategory(old.id);
                nav.pop();
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nome'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _budget,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
                labelText: 'Budget mensile (facoltativo)', suffixText: '€'),
          ),
          const SizedBox(height: 16),
          Text('Colore', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < 8; i++)
              InkWell(
                onTap: () => setState(() => _slot = i),
                customBorder: const CircleBorder(),
                child: CircleAvatar(
                  backgroundColor: v.slot(i),
                  child: _slot == i ? const Icon(Icons.check, color: Colors.white) : null,
                ),
              ),
          ]),
          const SizedBox(height: 16),
          Text('Icona', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(spacing: 4, runSpacing: 4, children: [
            for (final MapEntry(:key, :value) in categoryIcons.entries)
              IconButton(
                isSelected: _icon == key,
                style: _icon == key
                    ? IconButton.styleFrom(
                        backgroundColor: v.slot(_slot).withValues(alpha: 0.2))
                    : null,
                onPressed: () => setState(() => _icon = key),
                icon: Icon(value, color: _icon == key ? v.slot(_slot) : v.ink2),
              ),
          ]),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _save,
            child: const Padding(padding: EdgeInsets.all(12), child: Text('Salva')),
          ),
        ],
      ),
    );
  }
}
