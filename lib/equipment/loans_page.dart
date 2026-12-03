import 'package:flutter/material.dart';

import '../core/network/json_api.dart';
import '../core/theme/app_colors.dart';
import '../domain/entities/rehearsal_draft.dart';
import '../presentation/widgets/feature_page.dart';
import '../presentation/widgets/ministry_filter_bar.dart';
import '../rehearsals/rehearsal_widgets.dart';
import 'equipment.dart';
import 'equipment_api.dart';
import 'equipment_dialogs.dart';
import 'equipment_widgets.dart';

const _pageSize = 10;

enum _LoanFilter { all, active, overdue, returned }

class LoansPage extends StatefulWidget {
  const LoansPage({
    super.key,
    required this.api,
    required this.onBack,
    required this.loadMinistries,
  });

  final EquipmentApi api;
  final VoidCallback onBack;
  final Future<List<MinistryOption>> Function() loadMinistries;

  @override
  State<LoansPage> createState() => _LoansPageState();
}

class _LoansPageState extends State<LoansPage> {
  Future<({List<EquipmentLoan> items, int total})>? _future;
  List<MinistryOption> _ministries = const [];
  int? _ministryId;
  _LoanFilter _filter = _LoanFilter.all;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final ministries = await widget.loadMinistries();
      if (!mounted) return;
      setState(() => _ministries = ministries);
    } on Object {
      if (!mounted) return;
    }
    _reload();
  }

  void _reload() {
    final offset = (_page - 1) * _pageSize;
    final active = switch (_filter) {
      _LoanFilter.active || _LoanFilter.overdue => true,
      _LoanFilter.returned => false,
      _LoanFilter.all => null,
    };
    final overdue = _filter == _LoanFilter.overdue ? true : null;
    setState(() {
      _future = widget.api.fetchLoans(
        limit: _pageSize,
        offset: offset < 0 ? 0 : offset,
        ministryId: _ministryId,
        active: active,
        overdue: overdue,
      );
    });
  }

  Future<void> _returnLoan(EquipmentLoan loan) async {
    final saved = await showReturnLoanDialog(
      context: context,
      api: widget.api,
      loanId: loan.id,
      equipmentName: loan.equipment.name,
    );
    if (!mounted || !saved) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Devolución registrada.')),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: 'Préstamos',
      onBack: widget.onBack,
      child: Column(
        children: [
          if (_ministries.isNotEmpty)
            MinistryFilterBar(
              ministries: _ministries,
              selectedId: _ministryId,
              includeAll: true,
              onSelected: (id) {
                _ministryId = id;
                _page = 1;
                _reload();
              },
            ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final filter in _LoanFilter.values) ...[
                  if (filter != _LoanFilter.all) const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(_filterLabel(filter)),
                    selected: _filter == filter,
                    onSelected: (_) {
                      _filter = filter;
                      _page = 1;
                      _reload();
                    },
                    selectedColor: AppColors.black,
                    backgroundColor: AppColors.inputFill,
                    side: BorderSide.none,
                    labelStyle: TextStyle(
                      color: _filter == filter
                          ? AppColors.white
                          : AppColors.black,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<({List<EquipmentLoan> items, int total})>(
              future: _future,
              builder: (context, snapshot) {
                if (_future == null ||
                    snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  return FeatureMessage(
                    text: error is ApiCallException
                        ? error.message
                        : 'No se pudieron cargar los préstamos.',
                    action: 'Reintentar',
                    onAction: _reload,
                  );
                }
                final data = snapshot.data!;
                final bounds = pageBounds(
                  total: data.total,
                  page: _page,
                  pageSize: _pageSize,
                );
                return Column(
                  children: [
                    Expanded(
                      child: data.items.isEmpty
                          ? const FeatureMessage(
                              text: 'No hay préstamos con este filtro.',
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                              itemCount: data.items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final loan = data.items[index];
                                return _LoanCard(
                                  loan: loan,
                                  onReturn: loan.isOpen
                                      ? () => _returnLoan(loan)
                                      : null,
                                );
                              },
                            ),
                    ),
                    ListPaginationBar(
                      page: bounds.totalPages == 0
                          ? 1
                          : _page.clamp(1, bounds.totalPages),
                      totalPages: bounds.totalPages,
                      total: data.total,
                      fromIndex: bounds.fromIndex,
                      toIndex: bounds.toIndex,
                      noun: 'préstamos',
                      onPrevious: _page > 1 ? () => _go(_page - 1) : null,
                      onNext: _page < bounds.totalPages
                          ? () => _go(_page + 1)
                          : null,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _go(int page) {
    _page = page;
    _reload();
  }
}

String _filterLabel(_LoanFilter filter) {
  return switch (filter) {
    _LoanFilter.all => 'Todos',
    _LoanFilter.active => 'Activos',
    _LoanFilter.overdue => 'Vencidos',
    _LoanFilter.returned => 'Devueltos',
  };
}

class _LoanCard extends StatelessWidget {
  const _LoanCard({required this.loan, this.onReturn});

  final EquipmentLoan loan;
  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context) {
    return RoundedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loan.equipment.name,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            loan.equipment.detail,
            style: const TextStyle(fontSize: 12, color: AppColors.label),
          ),
          const SizedBox(height: 8),
          Text('Prestado a ${loan.borrower?.fullName ?? 'un miembro'}'),
          Text(
            '${loan.ministry.name} · ${formatLoanWhen(loan.borrowedAt)}',
            style: const TextStyle(fontSize: 12, color: AppColors.label),
          ),
          if (loan.expectedReturnAt != null)
            Text(
              'Devolución prevista: ${formatLoanWhen(loan.expectedReturnAt!)}',
              style: const TextStyle(fontSize: 12),
            ),
          if (loan.returnedAt != null)
            Text(
              'Devuelto: ${formatLoanWhen(loan.returnedAt!)}',
              style: const TextStyle(fontSize: 12),
            ),
          if (loan.overdue) ...[
            const SizedBox(height: 8),
            const FeatureChip(label: 'Vencido', color: AppColors.error),
          ],
          if (onReturn != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onReturn,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.black,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text('Registrar devolución'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
