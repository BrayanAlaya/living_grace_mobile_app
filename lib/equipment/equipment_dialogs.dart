import 'package:flutter/material.dart';

import '../core/json/json_read.dart';
import '../core/network/json_api.dart';
import '../core/theme/app_colors.dart';
import '../domain/entities/rehearsal_draft.dart';
import '../presentation/widgets/app_select_field.dart';
import '../presentation/widgets/app_text_field.dart';
import 'equipment.dart';
import 'equipment_api.dart';

Future<bool> showLendDialog({
  required BuildContext context,
  required EquipmentApi api,
  required int equipmentId,
  required Future<List<MinistryMember>> Function() loadMembers,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return _LendDialog(
        api: api,
        equipmentId: equipmentId,
        loadMembers: loadMembers,
      );
    },
  );
  return saved == true;
}

class _LendDialog extends StatefulWidget {
  const _LendDialog({
    required this.api,
    required this.equipmentId,
    required this.loadMembers,
  });

  final EquipmentApi api;
  final int equipmentId;
  final Future<List<MinistryMember>> Function() loadMembers;

  @override
  State<_LendDialog> createState() => _LendDialogState();
}

class _LendDialogState extends State<_LendDialog> {
  final _notes = TextEditingController();
  List<MinistryMember> _members = const [];
  int? _memberId;
  DateTime? _expected;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final members = await widget.loadMembers();
      if (!mounted) return;
      setState(() {
        _members = members;
        _memberId = members.isEmpty ? null : members.first.ministryMemberId;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is ApiCallException
            ? error.message
            : error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
      initialDate: _expected ?? now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_expected ?? now),
    );
    if (time == null || !mounted) return;
    setState(() {
      _expected = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    final memberId = _memberId;
    if (memberId == null) {
      setState(() => _error = 'Elige un miembro del ministerio.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.lend(
        equipmentId: widget.equipmentId,
        ministryMemberId: memberId,
        expectedReturnAt: _expected,
        notes: blankToNull(_notes.text),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
        _error = 'No se pudo registrar el préstamo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Prestar equipo',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: _loading
          ? const SizedBox(
              height: 80,
              child: Center(child: CircularProgressIndicator()),
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_members.isEmpty)
                    const Text('No hay miembros activos en este ministerio.')
                  else
                    AppSelectField<int>(
                      label: 'Miembro',
                      placeholder: 'Elige un miembro',
                      value: _memberId,
                      options: [
                        for (final member in _members)
                          AppSelectOption(
                            value: member.ministryMemberId,
                            label: member.fullName,
                          ),
                      ],
                      onChanged: (value) => setState(() => _memberId = value),
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _pickDate,
                    child: Text(
                      _expected == null
                          ? 'Fecha de devolución (opcional)'
                          : 'Devolver el ${_expected!.day}/${_expected!.month}/${_expected!.year}',
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppTextField(label: 'Notas', controller: _notes, maxLines: 3),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.error, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: _saving || _members.isEmpty ? null : _save,
          child: Text(_saving ? 'Guardando...' : 'Prestar'),
        ),
      ],
    );
  }
}

Future<bool> showReturnLoanDialog({
  required BuildContext context,
  required EquipmentApi api,
  required int loanId,
  required String equipmentName,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return _ReturnDialog(
        api: api,
        loanId: loanId,
        equipmentName: equipmentName,
      );
    },
  );
  return saved == true;
}

class _ReturnDialog extends StatefulWidget {
  const _ReturnDialog({
    required this.api,
    required this.loanId,
    required this.equipmentName,
  });

  final EquipmentApi api;
  final int loanId;
  final String equipmentName;

  @override
  State<_ReturnDialog> createState() => _ReturnDialogState();
}

class _ReturnDialogState extends State<_ReturnDialog> {
  final _notes = TextEditingController();
  EquipmentCondition _condition = EquipmentCondition.good;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.returnLoan(
        loanId: widget.loanId,
        condition: _condition,
        notes: blankToNull(_notes.text),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
        _error = 'No se pudo registrar la devolución.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Registrar devolución',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.equipmentName),
            const SizedBox(height: 12),
            AppSelectField<EquipmentCondition>(
              label: 'Condición al devolver',
              placeholder: 'Elige la condición',
              value: _condition,
              options: [
                for (final condition in EquipmentCondition.values)
                  AppSelectOption(value: condition, label: condition.label),
              ],
              onChanged: (value) => setState(() => _condition = value),
            ),
            const SizedBox(height: 12),
            AppTextField(label: 'Notas', controller: _notes, maxLines: 3),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.error, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Guardando...' : 'Devolver'),
        ),
      ],
    );
  }
}
