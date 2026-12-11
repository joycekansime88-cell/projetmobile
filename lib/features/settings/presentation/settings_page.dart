import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../app/theme.dart';
import '../../../core/utils/currency_utils.dart';
import '../../shell/app_providers.dart';
import '../data/settings_repository.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _currencyCtrl;
  late TextEditingController _deliveryCtrl;
  late TextEditingController _footerCtrl;
  String _logoPath = '';
  bool _ready = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = context.read<AppState>().settings;
      _nameCtrl = TextEditingController(text: s.pizzeriaName);
      _addressCtrl = TextEditingController(text: s.address);
      _phoneCtrl = TextEditingController(text: s.phone);
      _currencyCtrl = TextEditingController(text: s.currency);
      _deliveryCtrl = TextEditingController(text: '${s.deliveryFee}');
      _footerCtrl = TextEditingController(text: s.receiptFooter);
      _logoPath = s.logoPath;
      setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    if (_ready) {
      _nameCtrl.dispose();
      _addressCtrl.dispose();
      _phoneCtrl.dispose();
      _currencyCtrl.dispose();
      _deliveryCtrl.dispose();
      _footerCtrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Informations pizzeria',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Nom de la pizzeria'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Obligatoire' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressCtrl,
              decoration: const InputDecoration(labelText: 'Adresse'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              decoration: const InputDecoration(labelText: 'Téléphone'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _currencyCtrl,
              decoration: const InputDecoration(labelText: 'Devise'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _deliveryCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Frais de livraison (FC)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _footerCtrl,
              decoration: const InputDecoration(labelText: 'Pied de page reçu'),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Logo'),
              subtitle: Text(_logoPath.isEmpty ? 'Aucun logo' : _logoPath),
              trailing: IconButton(
                icon: const Icon(Icons.image),
                onPressed: () async {
                  final file = await ImagePicker().pickImage(source: ImageSource.gallery);
                  if (file != null) setState(() => _logoPath = file.path);
                },
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Enregistrement...' : 'Enregistrer'),
            ),
            const SizedBox(height: 24),
            const Divider(),
            const ListTile(
              leading: Icon(Icons.info_outline, color: AppColors.primary),
              title: Text('Mode hors ligne'),
              subtitle: Text(
                'Toutes les données sont stockées localement dans SQLite. '
                'Aucune connexion Internet n\'est requise.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final settings = AppSettings(
      pizzeriaName: _nameCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      currency: _currencyCtrl.text.trim().isEmpty ? 'FC' : _currencyCtrl.text.trim(),
      deliveryFee: CurrencyUtils.parse(_deliveryCtrl.text),
      receiptFooter: _footerCtrl.text.trim(),
      logoPath: _logoPath,
    );
    await context.read<AppState>().saveSettings(settings);
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paramètres enregistrés')),
      );
    }
  }
}
