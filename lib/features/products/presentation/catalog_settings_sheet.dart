import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../shell/app_providers.dart';
import '../domain/product_models.dart';

class CatalogSettingsSheet extends StatelessWidget {
  final Future<void> Function() onChanged;

  const CatalogSettingsSheet({super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const TabBar(
              tabs: [
                Tab(text: 'Catégories'),
                Tab(text: 'Suppléments'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _CategoryManager(onChanged: onChanged),
                  _ExtraManager(onChanged: onChanged),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CategoryManager extends StatefulWidget {
  final Future<void> Function() onChanged;

  const _CategoryManager({required this.onChanged});

  @override
  State<_CategoryManager> createState() => _CategoryManagerState();
}

class _CategoryManagerState extends State<_CategoryManager> {
  List<ProductCategory> _categories = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final categories = await context
        .read<AppState>()
        .productsRepo
        .getCategories();
    if (mounted) setState(() => _categories = categories);
  }

  Future<void> _edit(ProductCategory? category) async {
    final repository = context.read<AppState>().productsRepo;
    final name = TextEditingController(text: category?.name ?? '');
    final description = TextEditingController(
      text: category?.description ?? '',
    );
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(category == null ? 'Nouvelle catégorie' : 'Modifier'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Nom'),
            ),
            TextField(
              controller: description,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    if (save == true) {
      try {
        final value = ProductCategory(
          id: category?.id,
          name: name.text.trim(),
          description: description.text.trim().isEmpty
              ? null
              : description.text.trim(),
          createdAt: category?.createdAt ?? AppDateUtils.toSql(DateTime.now()),
        );
        if (category == null) {
          await repository.insertCategory(value);
        } else {
          await repository.updateCategory(value);
        }
        await _load();
        await widget.onChanged();
      } catch (error) {
        _showError(error);
      }
    }
    name.dispose();
    description.dispose();
  }

  Future<void> _delete(ProductCategory category) async {
    final repository = context.read<AppState>().productsRepo;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer la catégorie ?'),
        content: const Text(
          'Les produits de cette catégorie seront également supprimés.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await repository.deleteCategory(category.id!);
      await _load();
      await widget.onChanged();
    } catch (error) {
      _showError(error);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$error')));
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton.icon(
          onPressed: () => _edit(null),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter une catégorie'),
        ),
      ),
      ..._categories.map(
        (category) => ListTile(
          title: Text(category.name),
          subtitle: Text(category.description ?? ''),
          trailing: Wrap(
            children: [
              IconButton(
                tooltip: 'Modifier',
                onPressed: () => _edit(category),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Supprimer',
                onPressed: () => _delete(category),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _ExtraManager extends StatefulWidget {
  final Future<void> Function() onChanged;

  const _ExtraManager({required this.onChanged});

  @override
  State<_ExtraManager> createState() => _ExtraManagerState();
}

class _ExtraManagerState extends State<_ExtraManager> {
  List<ProductExtra> _extras = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final extras = await context.read<AppState>().productsRepo.getExtras();
    if (mounted) setState(() => _extras = extras);
  }

  Future<void> _edit(ProductExtra? extra) async {
    final repository = context.read<AppState>().productsRepo;
    final name = TextEditingController(text: extra?.name ?? '');
    final price = TextEditingController(text: '${extra?.price ?? ''}');
    var available = extra?.isAvailable ?? true;
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(extra == null ? 'Nouveau supplément' : 'Modifier'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nom'),
              ),
              TextField(
                controller: price,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Prix (FC)'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Disponible'),
                value: available,
                onChanged: (value) => setDialogState(() => available = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (save == true) {
      try {
        final parsedPrice = int.tryParse(price.text.trim());
        if (parsedPrice == null || parsedPrice < 0) {
          throw ArgumentError('Saisissez un prix valide.');
        }
        if (extra == null) {
          await repository.insertExtra(name: name.text, price: parsedPrice);
        } else {
          await repository.updateExtra(
            id: extra.id,
            name: name.text,
            price: parsedPrice,
            isAvailable: available,
          );
        }
        await _load();
        await widget.onChanged();
      } catch (error) {
        _showError(error);
      }
    }
    name.dispose();
    price.dispose();
  }

  Future<void> _delete(ProductExtra extra) async {
    final repository = context.read<AppState>().productsRepo;
    try {
      await repository.deleteExtra(extra.id);
      await _load();
      await widget.onChanged();
    } catch (error) {
      _showError(error);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$error')));
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton.icon(
          onPressed: () => _edit(null),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter un supplément'),
        ),
      ),
      ..._extras.map(
        (extra) => ListTile(
          title: Text(extra.name),
          subtitle: Text(
            '${CurrencyUtils.format(extra.price)}'
            '${extra.isAvailable ? '' : ' • Indisponible'}',
          ),
          trailing: Wrap(
            children: [
              IconButton(
                tooltip: 'Modifier',
                onPressed: () => _edit(extra),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Supprimer',
                onPressed: () => _delete(extra),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
