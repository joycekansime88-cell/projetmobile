import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/product_image.dart';
import '../../shell/app_providers.dart';
import '../domain/product_models.dart';

class ProductFormPage extends StatefulWidget {
  final int? productId;

  const ProductFormPage({super.key, this.productId});

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _ingredientsCtrl = TextEditingController();
  final _smallCtrl = TextEditingController();
  final _mediumCtrl = TextEditingController();
  final _largeCtrl = TextEditingController();

  int? _categoryId;
  List<ProductExtra> _availableExtras = [];
  final Set<int> _selectedExtraIds = {};
  bool _available = true;
  String? _imagePath;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final state = context.read<AppState>();
    if (state.categories.isNotEmpty) {
      _categoryId = state.categories.first.id;
    }
    _availableExtras = await state.productsRepo.getExtras();
    if (widget.productId != null) {
      final p = await state.productsRepo.getProduct(widget.productId!);
      if (p != null) {
        _nameCtrl.text = p.name;
        _descCtrl.text = p.description ?? '';
        _ingredientsCtrl.text = p.ingredientsText ?? '';
        _categoryId = p.categoryId;
        _available = p.isAvailable;
        _imagePath = p.imagePath;
        _selectedExtraIds.addAll(p.extras.map((extra) => extra.id));
        for (final s in p.sizes) {
          if (s.size == ProductSize.small) {
            _smallCtrl.text = '${s.price}';
          } else if (s.size == ProductSize.medium) {
            _mediumCtrl.text = '${s.price}';
          } else if (s.size == ProductSize.large) {
            _largeCtrl.text = '${s.price}';
          }
        }
      }
    }
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _ingredientsCtrl.dispose();
    _smallCtrl.dispose();
    _mediumCtrl.dispose();
    _largeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.productId == null ? 'Nouvelle pizza' : 'Modifier pizza',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: Column(
                children: [
                  ProductImage(path: _imagePath, size: 120),
                  TextButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.image),
                    label: const Text('Choisir une image'),
                  ),
                ],
              ),
            ),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Nom *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Obligatoire' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _categoryId,
              decoration: const InputDecoration(labelText: 'Catégorie *'),
              items: state.categories
                  .where((c) => c.id != null)
                  .map(
                    (c) => DropdownMenuItem(value: c.id!, child: Text(c.name)),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _categoryId = v),
              validator: (v) => v == null ? 'Obligatoire' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ingredientsCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Ingrédients'),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Disponible'),
              value: _available,
              onChanged: (v) => setState(() => _available = v),
            ),
            const SizedBox(height: 8),
            const Text(
              'Prix par taille (FC)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _smallCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Petite'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _mediumCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Moyenne'),
              validator: (v) => (v == null || CurrencyUtils.parse(v) <= 0)
                  ? 'Prix requis'
                  : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _largeCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Grande'),
            ),
            if (_availableExtras.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Suppléments proposés',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              ..._availableExtras.map(
                (extra) => CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _selectedExtraIds.contains(extra.id),
                  title: Text(extra.name),
                  subtitle: Text(
                    CurrencyUtils.format(
                      extra.price,
                      currency: state.settings.currency,
                    ),
                  ),
                  onChanged: (selected) => setState(() {
                    if (selected == true) {
                      _selectedExtraIds.add(extra.id);
                    } else {
                      _selectedExtraIds.remove(extra.id);
                    }
                  }),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Enregistrement...' : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file != null) {
      setState(() => _imagePath = file.path);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _categoryId == null) return;
    setState(() => _saving = true);
    final state = context.read<AppState>();
    final now = AppDateUtils.toSql(DateTime.now());

    try {
      final sizes = <ProductSizePrice>[];
      void addSize(String size, String text) {
        final price = CurrencyUtils.parse(text);
        if (price > 0) {
          sizes.add(
            ProductSizePrice(
              productId: widget.productId ?? 0,
              size: size,
              price: price,
            ),
          );
        }
      }

      addSize(ProductSize.small, _smallCtrl.text);
      addSize(ProductSize.medium, _mediumCtrl.text);
      addSize(ProductSize.large, _largeCtrl.text);

      if (sizes.isEmpty) {
        throw Exception('Au moins un prix est requis');
      }

      final product = Product(
        id: widget.productId,
        categoryId: _categoryId!,
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        imagePath: _imagePath,
        isAvailable: _available,
        ingredientsText: _ingredientsCtrl.text.trim().isEmpty
            ? null
            : _ingredientsCtrl.text.trim(),
        createdAt: now,
        updatedAt: now,
        extras: _availableExtras
            .where((extra) => _selectedExtraIds.contains(extra.id))
            .toList(),
      );

      if (widget.productId == null) {
        await state.productsRepo.insertProduct(product, sizes);
      } else {
        await state.productsRepo.updateProduct(product, sizes);
      }
      await state.refreshProducts();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
