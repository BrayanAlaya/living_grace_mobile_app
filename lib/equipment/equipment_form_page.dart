import 'package:flutter/material.dart';

import '../core/json/json_read.dart';
import '../core/network/json_api.dart';
import '../core/theme/app_colors.dart';
import '../domain/entities/rehearsal_draft.dart';
import '../presentation/widgets/app_select_field.dart';
import '../presentation/widgets/app_text_field.dart';
import '../presentation/widgets/feature_page.dart';
import '../presentation/widgets/primary_button.dart';
import 'equipment.dart';
import 'equipment_api.dart';

class EquipmentFormPage extends StatefulWidget {
  const EquipmentFormPage({
    super.key,
    required this.api,
    required this.onBack,
    required this.onSaved,
    required this.loadMinistries,
    this.item,
  });

  final EquipmentApi api;
  final VoidCallback onBack;
  final VoidCallback onSaved;
  final Future<List<MinistryOption>> Function() loadMinistries;
  final EquipmentItem? item;

  @override
  State<EquipmentFormPage> createState() => _EquipmentFormPageState();
}

class _EquipmentFormPageState extends State<EquipmentFormPage> {
  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _brand;
  late final TextEditingController _model;
  late final TextEditingController _serial;
  late final TextEditingController _description;
  List<MinistryOption> _ministries = const [];
  int? _ministryId;
  EquipmentCondition _condition = EquipmentCondition.good;
  EquipmentStatus _status = EquipmentStatus.available;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _name = TextEditingController(text: item?.name ?? '');
    _category = TextEditingController(text: item?.category ?? '');
    _brand = TextEditingController(text: item?.brand ?? '');
    _model = TextEditingController(text: item?.model ?? '');
    _serial = TextEditingController(text: item?.serialNumber ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _condition = item?.condition ?? EquipmentCondition.good;
    _status = item?.status ?? EquipmentStatus.available;
    _ministryId = item?.ministry.id;
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _brand.dispose();
    _model.dispose();
    _serial.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_editing) {
      setState(() => _loading = false);
      return;
    }
    try {
      final ministries = await widget.loadMinistries();
      if (!mounted) return;
      setState(() {
        _ministries = ministries;
        _ministryId = ministries.isEmpty ? null : ministries.first.id;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final category = _category.text.trim();
    if (name.isEmpty || category.isEmpty) {
      setState(() => _error = 'El nombre y la categoría son obligatorios.');
      return;
    }
    if (!_editing && _ministryId == null) {
      setState(() => _error = 'Elige el ministerio del equipo.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final item = widget.item;
      if (item == null) {
        await widget.api.create(
          ministryId: _ministryId!,
          name: name,
          category: category,
          condition: _condition,
          brand: blankToNull(_brand.text),
          model: blankToNull(_model.text),
          serialNumber: blankToNull(_serial.text),
          description: blankToNull(_description.text),
        );
      } else {
        await widget.api.update(item.id, {
          'name': name,
          'category': category,
          'condition': _condition.apiValue,
          'status': _status.apiValue,
          'brand': blankToNull(_brand.text),
          'model': blankToNull(_model.text),
          'serial_number': blankToNull(_serial.text),
          'description': blankToNull(_description.text),
        });
      }
      if (!mounted) return;
      widget.onSaved();
    } on ApiCallException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo guardar el equipo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: _editing ? 'Editar equipo' : 'Nuevo equipo',
      onBack: _saving ? () {} : widget.onBack,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                if (_editing)
                  Text(
                    widget.item!.ministry.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.label,
                    ),
                  )
                else
                  AppSelectField<int>(
                    label: 'Ministerio',
                    placeholder: 'Elige un ministerio',
                    value: _ministryId,
                    options: [
                      for (final ministry in _ministries)
                        AppSelectOption(
                          value: ministry.id,
                          label: ministry.name,
                        ),
                    ],
                    onChanged: (value) => setState(() => _ministryId = value),
                  ),
                const SizedBox(height: 16),
                AppTextField(label: 'Nombre', controller: _name),
                const SizedBox(height: 16),
                AppTextField(label: 'Categoría', controller: _category),
                const SizedBox(height: 16),
                AppSelectField<EquipmentCondition>(
                  label: 'Condición',
                  placeholder: 'Elige la condición',
                  value: _condition,
                  options: [
                    for (final condition in EquipmentCondition.values)
                      AppSelectOption(
                        value: condition,
                        label: condition.label,
                      ),
                  ],
                  onChanged: (value) => setState(() => _condition = value),
                ),
                if (_editing) ...[
                  const SizedBox(height: 16),
                  AppSelectField<EquipmentStatus>(
                    label: 'Estado',
                    placeholder: 'Elige el estado',
                    value: _status,
                    options: [
                      for (final status in EquipmentStatus.values)
                        AppSelectOption(value: status, label: status.label),
                    ],
                    onChanged: (value) => setState(() => _status = value),
                  ),
                ],
                const SizedBox(height: 16),
                AppTextField(label: 'Marca', controller: _brand),
                const SizedBox(height: 16),
                AppTextField(label: 'Modelo', controller: _model),
                const SizedBox(height: 16),
                AppTextField(label: 'Número de serie', controller: _serial),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Descripción',
                  controller: _description,
                  maxLines: 3,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.error, fontSize: 13),
                  ),
                ],
                const SizedBox(height: 24),
                PrimaryButton(
                  label: _editing ? 'Guardar cambios' : 'Registrar equipo',
                  isLoading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
    );
  }
}
