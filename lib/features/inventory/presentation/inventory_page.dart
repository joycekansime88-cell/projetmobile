import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../shell/app_providers.dart';
import '../domain/inventory_models.dart';

class InventoryPage extends StatelessWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final low = state.ingredients.where((i) => i.isLow).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Stocks'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Ingrédients'),
              Tab(text: 'Mouvements'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => state.refreshInventory(),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editIngredient(context),
          icon: const Icon(Icons.add),
          label: const Text('Ingrédient'),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.all(12),
              children: [
                if (low.isNotEmpty)
                  Card(
                    color: AppColors.danger.withValues(alpha: 0.08),
                    child: ListTile(
                      leading: const Icon(
                        Icons.warning_amber,
                        color: AppColors.danger,
                      ),
                      title: Text('${low.length} stock(s) faible(s)'),
                      subtitle: Text(low.map((e) => e.name).join(', ')),
                    ),
                  ),
                ...state.ingredients.map(
                  (ing) => Card(
                    child: ListTile(
                      title: Text(ing.name),
                      subtitle: Text(
                        'Seuil alerte: ${ing.alertThreshold} ${ing.unit}',
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${ing.quantity.toStringAsFixed(2)} ${ing.unit}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: ing.isLow
                                  ? AppColors.danger
                                  : AppColors.success,
                            ),
                          ),
                          if (ing.isLow)
                            const Text(
                              'Faible',
                              style: TextStyle(
                                color: AppColors.danger,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                      onTap: () => _ingredientActions(context, ing),
                    ),
                  ),
                ),
              ],
            ),
            ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: state.movements.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (_, i) {
                final m = state.movements[i];
                final entree = m.type == 'entree';
                return Card(
                  child: ListTile(
                    leading: Icon(
                      entree ? Icons.arrow_downward : Icons.arrow_upward,
                      color: entree ? AppColors.success : AppColors.secondary,
                    ),
                    title: Text(
                      m.ingredientName ?? 'Ingrédient #${m.ingredientId}',
                    ),
                    subtitle: Text(
                      '${m.reason ?? m.type}\n'
                      '${AppDateUtils.format(AppDateUtils.tryParse(m.createdAt) ?? DateTime.now())}',
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      '${entree ? '+' : '-'}${m.quantity.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: entree ? AppColors.success : AppColors.secondary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ingredientActions(BuildContext context, Ingredient ing) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Modifier'),
              onTap: () => Navigator.pop(ctx, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.add_box),
              title: const Text('Entrée de stock'),
              onTap: () => Navigator.pop(ctx, 'in'),
            ),
            ListTile(
              leading: const Icon(Icons.outbox),
              title: const Text('Sortie manuelle'),
              onTap: () => Navigator.pop(ctx, 'out'),
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: AppColors.danger),
              title: const Text('Supprimer'),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );

    if (!context.mounted || action == null) return;
    final state = context.read<AppState>();
    if (action == 'edit') {
      await _editIngredient(context, ingredient: ing);
    } else if (action == 'in' || action == 'out') {
      await _moveStock(context, ing, action == 'in' ? 'entree' : 'sortie');
    } else if (action == 'delete') {
      await state.inventoryRepo.deleteIngredient(ing.id!);
      await state.refreshInventory();
    }
  }

  Future<void> _editIngredient(
    BuildContext context, {
    Ingredient? ingredient,
  }) async {
    final nameCtrl = TextEditingController(text: ingredient?.name ?? '');
    final qtyCtrl = TextEditingController(
      text: ingredient?.quantity.toString() ?? '0',
    );
    final unitCtrl = TextEditingController(text: ingredient?.unit ?? 'kg');
    final alertCtrl = TextEditingController(
      text: ingredient?.alertThreshold.toString() ?? '1',
    );
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ingredient == null ? 'Nouvel ingrédient' : 'Modifier'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nom *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Obligatoire' : null,
              ),
              TextFormField(
                controller: qtyCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Quantité'),
              ),
              TextFormField(
                controller: unitCtrl,
                decoration: const InputDecoration(labelText: 'Unité'),
              ),
              TextFormField(
                controller: alertCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Seuil alerte'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (ok != true || !context.mounted) return;
    final state = context.read<AppState>();
    final data = Ingredient(
      id: ingredient?.id,
      name: nameCtrl.text.trim(),
      quantity: double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 0,
      unit: unitCtrl.text.trim(),
      alertThreshold: double.tryParse(alertCtrl.text.replaceAll(',', '.')) ?? 0,
      createdAt: ingredient?.createdAt ?? AppDateUtils.toSql(DateTime.now()),
    );
    if (ingredient == null) {
      await state.inventoryRepo.insertIngredient(data);
    } else {
      await state.inventoryRepo.updateIngredient(data);
    }
    await state.refreshInventory();
  }

  Future<void> _moveStock(
    BuildContext context,
    Ingredient ing,
    String type,
  ) async {
    final qtyCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(type == 'entree' ? 'Entrée stock' : 'Sortie stock'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(ing.name),
            TextField(
              controller: qtyCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: 'Quantité (${ing.unit})'),
            ),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Motif'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Valider'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final qty = double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 0;
    if (qty <= 0) return;
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await state.inventoryRepo.addStockMovement(
        ingredientId: ing.id!,
        type: type,
        quantity: qty,
        reason: reasonCtrl.text.trim().isEmpty
            ? (type == 'entree' ? 'Réapprovisionnement' : 'Ajustement')
            : reasonCtrl.text.trim(),
      );
      await state.refreshInventory();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('$e'), backgroundColor: AppColors.danger),
      );
    }
  }
}
