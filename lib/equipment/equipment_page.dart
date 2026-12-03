import 'dart:async';

import 'package:flutter/material.dart';

import '../core/network/json_api.dart';
import '../core/theme/app_colors.dart';
import '../domain/entities/rehearsal_draft.dart';
import '../presentation/widgets/feature_page.dart';
import '../presentation/widgets/ministry_filter_bar.dart';
import '../rehearsals/rehearsal_widgets.dart';
import 'equipment.dart';
import 'equipment_api.dart';
import 'equipment_detail_page.dart';
import 'equipment_form_page.dart';
import 'equipment_widgets.dart';

const _pageSize = 10;

class EquipmentPage extends StatefulWidget {
  const EquipmentPage({
    super.key,
    required this.api,
    required this.onBack,
    required this.loadMinistries,
    required this.loadMembers,
  });

  final EquipmentApi api;
  final VoidCallback onBack;
  final Future<List<MinistryOption>> Function() loadMinistries;
  final Future<List<MinistryMember>> Function(int ministryId) loadMembers;

  @override
  State<EquipmentPage> createState() => _EquipmentPageState();
}

class _EquipmentPageState extends State<EquipmentPage> {
  Timer? _debounce;
  Future<({List<EquipmentItem> items, int total})>? _future;
  List<MinistryOption> _ministries = const [];
  int? _ministryId;
  EquipmentStatus? _status;
  int _page = 1;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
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
    setState(() {
      _future = widget.api.fetchPage(
        limit: _pageSize,
        offset: offset < 0 ? 0 : offset,
        ministryId: _ministryId,
        status: _status,
        search: _search,
      );
    });
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _search = value.trim();
      _page = 1;
      _reload();
    });
  }

  Future<void> _openCreate() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (routeContext) => EquipmentFormPage(
          api: widget.api,
          loadMinistries: widget.loadMinistries,
          onBack: () => Navigator.of(routeContext).pop(),
          onSaved: () => Navigator.of(routeContext).pop(true),
        ),
      ),
    );
    if (created == true) _reload();
  }

  Future<void> _openDetail(EquipmentItem item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EquipmentDetailPage(
          api: widget.api,
          equipmentId: item.id,
          loadMinistries: widget.loadMinistries,
          loadMembers: widget.loadMembers,
        ),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: 'Inventario',
      onBack: widget.onBack,
      headerAction: CircleIconButton(
        icon: Icons.add,
        onPressed: _openCreate,
      ),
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
                _StatusFilter(
                  label: 'Todos',
                  selected: _status == null,
                  onTap: () {
                    _status = null;
                    _page = 1;
                    _reload();
                  },
                ),
                for (final status in EquipmentStatus.values) ...[
                  const SizedBox(width: 8),
                  _StatusFilter(
                    label: status.label,
                    selected: _status == status,
                    onTap: () {
                      _status = status;
                      _page = 1;
                      _reload();
                    },
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: TextField(
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: 'Buscar nombre, marca, modelo o serie',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.inputFill,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<({List<EquipmentItem> items, int total})>(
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
                        : 'No se pudo cargar el inventario.',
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
                              text: 'No hay equipos con este filtro.',
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                              itemCount: data.items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final item = data.items[index];
                                return RoundedCard(
                                  onTap: () => _openDetail(item),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.name,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          EquipmentStatusChip(
                                            status: item.status,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        item.subtitle,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.label,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${item.ministry.name} · ${item.condition.label}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ],
                                  ),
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
                      noun: 'equipos',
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

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({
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
