import 'package:flutter/material.dart';

import '../core/network/json_api.dart';
import '../core/theme/app_colors.dart';
import '../presentation/widgets/feature_page.dart';
import '../rehearsals/rehearsal_widgets.dart';
import 'equipment.dart';
import 'equipment_api.dart';
import 'equipment_widgets.dart';

class MyLoansPage extends StatefulWidget {
  const MyLoansPage({super.key, required this.api, this.onBack});

  final EquipmentApi api;
  final VoidCallback? onBack;

  @override
  State<MyLoansPage> createState() => _MyLoansPageState();
}

class _MyLoansPageState extends State<MyLoansPage> {
  Future<List<PersonalLoan>>? _future;
  bool? _active;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = widget.api.fetchMyLoans(active: _active);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: 'Mis préstamos',
      onBack: widget.onBack,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Row(
              children: [
                _Filter(
                  label: 'Todos',
                  selected: _active == null,
                  onTap: () {
                    _active = null;
                    _reload();
                  },
                ),
                const SizedBox(width: 8),
                _Filter(
                  label: 'Activos',
                  selected: _active == true,
                  onTap: () {
                    _active = true;
                    _reload();
                  },
                ),
                const SizedBox(width: 8),
                _Filter(
                  label: 'Devueltos',
                  selected: _active == false,
                  onTap: () {
                    _active = false;
                    _reload();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<PersonalLoan>>(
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
                        : 'No se pudieron cargar tus préstamos.',
                    action: 'Reintentar',
                    onAction: _reload,
                  );
                }
                final loans = snapshot.data ?? const <PersonalLoan>[];
                if (loans.isEmpty) {
                  return const FeatureMessage(
                    text: 'No tienes préstamos para mostrar.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: loans.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final loan = loans[index];
                      return RoundedCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loan.equipment.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              loan.equipment.detail,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.label,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(loan.ministry.name),
                            Text(
                              'Desde ${formatLoanWhen(loan.borrowedAt)}',
                              style: const TextStyle(fontSize: 12),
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
                            Text(
                              'Condición al prestar: ${loan.conditionAtLoan.label}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            if (loan.overdue) ...[
                              const SizedBox(height: 8),
                              const FeatureChip(
                                label: 'Vencido',
                                color: AppColors.error,
                              ),
                            ],
                          ],
                        ),
                      );
                    },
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

class _Filter extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.black,
      backgroundColor: AppColors.inputFill,
      side: BorderSide.none,
      labelStyle: TextStyle(
        color: selected ? AppColors.white : AppColors.black,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
    );
  }
}
