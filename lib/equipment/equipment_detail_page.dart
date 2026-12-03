import 'package:flutter/material.dart';

import '../core/network/json_api.dart';
import '../core/theme/app_colors.dart';
import '../domain/entities/rehearsal_draft.dart';
import '../presentation/widgets/feature_page.dart';
import '../rehearsals/rehearsal_widgets.dart';
import 'equipment.dart';
import 'equipment_api.dart';
import 'equipment_dialogs.dart';
import 'equipment_form_page.dart';
import 'equipment_widgets.dart';

class EquipmentDetailPage extends StatefulWidget {
  const EquipmentDetailPage({
    super.key,
    required this.api,
    required this.equipmentId,
    required this.loadMinistries,
    required this.loadMembers,
  });

  final EquipmentApi api;
  final int equipmentId;
  final Future<List<MinistryOption>> Function() loadMinistries;
  final Future<List<MinistryMember>> Function(int ministryId) loadMembers;

  @override
  State<EquipmentDetailPage> createState() => _EquipmentDetailPageState();
}

class _EquipmentDetailPageState extends State<EquipmentDetailPage> {
  EquipmentItem? _item;
  List<EquipmentLoan> _history = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _item == null;
      _error = null;
    });
    try {
      final item = await widget.api.fetchDetail(widget.equipmentId);
      final history = await widget.api.fetchItemLoans(widget.equipmentId);
      if (!mounted) return;
      setState(() {
        _item = item;
        _history = history;
        _loading = false;
      });
    } on ApiCallException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _item == null ? error.message : _error;
      });
      if (_item != null) _snack(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _item == null ? 'No se pudo cargar el equipo.' : _error;
      });
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit() async {
    final item = _item;
    if (item == null || _busy) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (routeContext) => EquipmentFormPage(
          api: widget.api,
          item: item,
          loadMinistries: widget.loadMinistries,
          onBack: () => Navigator.of(routeContext).pop(),
          onSaved: () => Navigator.of(routeContext).pop(true),
        ),
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _delete() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Retirar equipo',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'El equipo se retirará del inventario y se conservará su historial.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Retirar'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.api.delete(widget.equipmentId);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiCallException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack('No se pudo retirar el equipo.');
    }
  }

  Future<void> _lend() async {
    final item = _item;
    if (item == null || _busy) return;
    final saved = await showLendDialog(
      context: context,
      api: widget.api,
      equipmentId: item.id,
      loadMembers: () => widget.loadMembers(item.ministry.id),
    );
    if (saved) {
      _snack('Préstamo registrado.');
      await _load();
    }
  }

  Future<void> _returnLoan(EquipmentLoan loan) async {
    if (_busy) return;
    final saved = await showReturnLoanDialog(
      context: context,
      api: widget.api,
      loanId: loan.id,
      equipmentName: loan.equipment.name,
    );
    if (saved) {
      _snack('Devolución registrada.');
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    return FeaturePage(
      title: 'Equipo',
      onBack: () => Navigator.of(context).pop(),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : item == null
          ? FeatureMessage(
              text: _error ?? 'No se pudo cargar el equipo.',
              action: 'Reintentar',
              onAction: _load,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                RoundedCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          EquipmentStatusChip(status: item.status),
                        ],
                      ),
                      _line('Ministerio', item.ministry.name),
                      _line('Categoría', item.category),
                      _line('Condición', item.condition.label),
                      if (item.brand != null) _line('Marca', item.brand!),
                      if (item.model != null) _line('Modelo', item.model!),
                      if (item.serialNumber != null)
                        _line('Serie', item.serialNumber!),
                      if (item.description != null)
                        _line('Descripción', item.description!),
                      if (item.activeLoan != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Prestado a ${item.activeLoan!.borrower?.fullName ?? 'un miembro'}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (item.activeLoan!.overdue)
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: FeatureChip(
                              label: 'Vencido',
                              color: AppColors.error,
                            ),
                          ),
                      ],
                      const SizedBox(height: 16),
                      if (item.status == EquipmentStatus.available)
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _busy ? null : _lend,
                            icon: const Icon(Icons.handshake_outlined),
                            label: const Text('Prestar'),
                            style: _filled,
                          ),
                        ),
                      if (item.activeLoan != null) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _returnLoan(item.activeLoan!),
                            icon: const Icon(Icons.assignment_return_outlined),
                            label: const Text('Registrar devolución'),
                            style: _filled,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _busy ? null : _delete,
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Retirar'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: const BorderSide(color: AppColors.error),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _busy ? null : _edit,
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Editar'),
                              style: _filled,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Historial de préstamos',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                if (_history.isEmpty)
                  const Text(
                    'Este equipo no tiene préstamos.',
                    style: TextStyle(color: AppColors.label),
                  )
                else
                  for (final loan in _history) ...[
                    RoundedCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loan.borrower?.fullName ?? 'Miembro',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            loan.isOpen
                                ? 'Desde ${formatLoanWhen(loan.borrowedAt)}'
                                : 'Devuelto el ${formatLoanWhen(loan.returnedAt!)}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          if (loan.overdue)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: FeatureChip(
                                label: 'Vencido',
                                color: AppColors.error,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(fontSize: 13),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

final _filled = FilledButton.styleFrom(
  backgroundColor: AppColors.black,
  foregroundColor: AppColors.white,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
  padding: const EdgeInsets.symmetric(vertical: 12),
);
