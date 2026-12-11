import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/currency_utils.dart';
import '../../../core/widgets/product_image.dart';
import '../../shell/app_providers.dart';
import 'catalog_settings_sheet.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  String _query = '';
  int? _categoryId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final products = state.catalog.where((product) {
      if (_categoryId != null && product.categoryId != _categoryId) {
        return false;
      }
      if (_query.isEmpty) return true;
      return product.name.toLowerCase().contains(_query.toLowerCase()) ||
          (product.description?.toLowerCase().contains(_query.toLowerCase()) ??
              false);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Produits'),
        actions: [
          IconButton(
            tooltip: 'Gérer catégories et suppléments',
            icon: const Icon(Icons.tune),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) =>
                  CatalogSettingsSheet(onChanged: state.refreshProducts),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: state.refreshProducts,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/products/new'),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Rechercher un produit...',
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Toutes'),
                    selected: _categoryId == null,
                    onSelected: (_) => setState(() => _categoryId = null),
                  ),
                ),
                ...state.categories.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(category.name),
                      selected: _categoryId == category.id,
                      onSelected: (_) =>
                          setState(() => _categoryId = category.id!),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: products.isEmpty
                ? const Center(child: Text('Aucun produit'))
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final product = products[index];
                      return Card(
                        child: ListTile(
                          leading: ProductImage(
                            path: product.imagePath,
                            size: 56,
                          ),
                          title: Text(product.name),
                          subtitle: Text(
                            '${product.categoryName ?? ''} • '
                            '${product.isAvailable ? 'Disponible' : 'Indisponible'}\n'
                            'dès ${CurrencyUtils.format(product.minPrice, currency: state.settings.currency)}',
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'edit') {
                                context.push('/products/edit/${product.id}');
                              } else if (value == 'delete') {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Text('Supprimer ?'),
                                    content: Text(
                                      'Supprimer ${product.name} ?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, false),
                                        child: const Text('Annuler'),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, true),
                                        child: const Text('Supprimer'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed == true) {
                                  await state.productsRepo.deleteProduct(
                                    product.id!,
                                  );
                                  await state.refreshProducts();
                                }
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Modifier'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Supprimer'),
                              ),
                            ],
                          ),
                          onTap: () =>
                              context.push('/products/edit/${product.id}'),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
