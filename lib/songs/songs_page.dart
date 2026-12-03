import 'dart:async';

import 'package:flutter/material.dart';

import '../core/network/json_api.dart';
import '../core/theme/app_colors.dart';
import '../presentation/widgets/feature_page.dart';
import '../presentation/widgets/ministry_filter_bar.dart';
import '../rehearsals/rehearsal_widgets.dart';
import 'song.dart';
import 'song_api.dart';
import 'song_detail_page.dart';
import 'song_form_page.dart';

const _pageSize = 10;

class SongsPage extends StatefulWidget {
  const SongsPage({super.key, required this.api, required this.onBack});

  final SongApi api;
  final VoidCallback onBack;

  @override
  State<SongsPage> createState() => _SongsPageState();
}

class _SongsPageState extends State<SongsPage> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  Future<({List<Song> items, int total})>? _future;
  int _page = 1;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    final offset = (_page - 1) * _pageSize;
    setState(() {
      _future = widget.api.fetchPage(
        limit: _pageSize,
        offset: offset < 0 ? 0 : offset,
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
        builder: (routeContext) => SongFormPage(
          api: widget.api,
          onBack: () => Navigator.of(routeContext).pop(),
          onSaved: () => Navigator.of(routeContext).pop(true),
        ),
      ),
    );
    if (created == true) _reload();
  }

  Future<void> _openDetail(Song song) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SongDetailPage(api: widget.api, songId: song.id),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: 'Canciones',
      onBack: widget.onBack,
      headerAction: CircleIconButton(
        icon: Icons.add,
        onPressed: _openCreate,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: 'Buscar por título o artista',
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
            child: FutureBuilder<({List<Song> items, int total})>(
              future: _future,
              builder: (context, snapshot) {
                if (_future == null ||
                    snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  final message = error is ApiCallException
                      ? error.message
                      : 'No se pudieron cargar las canciones.';
                  return FeatureMessage(
                    text: message,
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
                              text: 'No hay canciones en el catálogo.',
                            )
                          : RefreshIndicator(
                              onRefresh: () async => _reload(),
                              child: ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                                itemCount: data.items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final song = data.items[index];
                                  return RoundedCard(
                                    onTap: () => _openDetail(song),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          song.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        if (song.subtitle.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            song.subtitle,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.label,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
                                },
                              ),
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
                      noun: 'canciones',
                      onPrevious: _page > 1 ? () => _goToPage(_page - 1) : null,
                      onNext: _page < bounds.totalPages
                          ? () => _goToPage(_page + 1)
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

  void _goToPage(int page) {
    _page = page;
    _reload();
  }
}
