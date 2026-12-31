import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/providers/database_providers.dart';
import 'all_transactions_widgets.dart';
import 'quick_add_sheet.dart';
import 'transaction_detail_screen.dart';

class AllTransactionsScreen extends ConsumerStatefulWidget {
  const AllTransactionsScreen({super.key});

  @override
  ConsumerState<AllTransactionsScreen> createState() =>
      _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends ConsumerState<AllTransactionsScreen> {
  static const int _pageSize = 20;

  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _typeFilter = 'All';
  String _modeFilter = 'All';
  String _dateFilter = 'All Time';
  DateTimeRange? _customRange;
  int? _categoryFilterId;
  bool _receiptsOnly = false;
  String _sortBy = 'Newest';
  int _loadedCount = _pageSize;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      setState(() => _loadedCount += _pageSize);
    }
  }

  void _resetPagination() {
    _loadedCount = _pageSize;
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  String _formatDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: _customRange ??
          DateTimeRange(
            start: DateTime(now.year, now.month, 1),
            end: now,
          ),
    );
    if (picked == null) return;
    setState(() {
      _customRange = picked;
      _dateFilter = 'Custom';
      _resetPagination();
    });
  }

  String _customRangeLabel() {
    final r = _customRange;
    if (r == null) return 'Custom';
    return '${r.start.day}/${r.start.month} – ${r.end.day}/${r.end.month}';
  }

  bool _matchesDateFilter(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    switch (_dateFilter) {
      case 'Today':
        return d == today;
      case 'This Week':
        final monday = today.subtract(Duration(days: today.weekday - 1));
        return !d.isBefore(monday) && !d.isAfter(today);
      case 'This Month':
        return d.year == today.year && d.month == today.month;
      case 'Custom':
        final r = _customRange;
        if (r == null) return true;
        final start = DateTime(r.start.year, r.start.month, r.start.day);
        final end = DateTime(r.end.year, r.end.month, r.end.day);
        return !d.isBefore(start) && !d.isAfter(end);
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final symbol = ref.watch(currencySymbolProvider);
    final allTx = ref.watch(allTransactionsProvider).valueOrNull ?? const [];
    final categories =
        ref.watch(activeCategoriesProvider).valueOrNull ?? const [];
    final attachments =
        ref.watch(attachmentsProvider).valueOrNull ?? const [];

    final categoryById = {for (final c in categories) c.id: c};
    final attachmentCounts = <int, int>{};
    for (final a in attachments) {
      if (a.ownerType == 'transaction') {
        attachmentCounts[a.ownerId] = (attachmentCounts[a.ownerId] ?? 0) + 1;
      }
    }

    final q = _searchQuery.trim().toLowerCase();
    final filtered = allTx.where((tx) {
      if (_typeFilter == 'Spent' && tx.type == 'income') return false;
      if (_typeFilter == 'Got' && tx.type != 'income') return false;
      if (_modeFilter != 'All' && tx.paymentMode != _modeFilter) {
        return false;
      }
      if (_categoryFilterId != null && tx.categoryId != _categoryFilterId) {
        return false;
      }
      if (_receiptsOnly && (attachmentCounts[tx.id] ?? 0) == 0) {
        return false;
      }
      if (!_matchesDateFilter(tx.date)) return false;
      if (q.isEmpty) return true;
      final catName = categoryById[tx.categoryId]?.name.toLowerCase() ?? '';
      return tx.note.toLowerCase().contains(q) ||
          catName.contains(q) ||
          tx.paymentMode.toLowerCase().contains(q);
    }).toList();

    switch (_sortBy) {
      case 'Oldest':
        filtered.sort((a, b) => a.date.compareTo(b.date));
      case 'Highest':
        filtered.sort((a, b) => b.amount.compareTo(a.amount));
      case 'Lowest':
        filtered.sort((a, b) => a.amount.compareTo(b.amount));
      default:
        filtered.sort((a, b) => b.date.compareTo(a.date));
    }

    double totalSpent = 0;
    double totalIncome = 0;
    for (final tx in filtered) {
      if (tx.type == 'income') {
        totalIncome += tx.amount;
      } else {
        totalSpent += tx.amount;
      }
    }

    final visibleCount = _loadedCount.clamp(0, filtered.length);
    final hasMore = visibleCount < filtered.length;
    final hasActiveFilters = _typeFilter != 'All' ||
        _modeFilter != 'All' ||
        _dateFilter != 'All Time' ||
        _categoryFilterId != null ||
        _receiptsOnly ||
        _sortBy != 'Newest' ||
        q.isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F1F5),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() {
                    _searchQuery = v;
                    _resetPagination();
                  }),
                  decoration: InputDecoration(
                    hintText: 'Search notes, category, Cash, UPI...',
                    hintStyle: TextStyle(color: t.textMuted, fontSize: 14),
                    prefixIcon:
                        Icon(Icons.search_rounded, size: 20, color: t.textMuted),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: t.textMuted,
                            ),
                            onPressed: () => setState(() {
                              _searchController.clear();
                              _searchQuery = '';
                              _resetPagination();
                            }),
                          ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final opt in const ['All', 'Spent', 'Got'])
                      TxFilterPill(
                        label: opt,
                        selected: _typeFilter == opt,
                        onTap: () => setState(() {
                          _typeFilter = opt;
                          _resetPagination();
                        }),
                      ),
                    const SizedBox(width: 8),
                    for (final opt in const [
                      'All Time',
                      'Today',
                      'This Week',
                      'This Month',
                    ])
                      TxFilterPill(
                        label: opt,
                        selected: _dateFilter == opt,
                        onTap: () => setState(() {
                          _dateFilter = opt;
                          _resetPagination();
                        }),
                      ),
                    TxFilterPill(
                      label: _dateFilter == 'Custom'
                          ? _customRangeLabel()
                          : 'Pick Dates',
                      selected: _dateFilter == 'Custom',
                      onTap: _pickCustomDateRange,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 7),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final opt in ['All', ...kPaymentModes])
                      TxFilterPill(
                        label: opt == 'All' ? 'All Payments' : opt,
                        selected: _modeFilter == opt,
                        onTap: () => setState(() {
                          _modeFilter = opt;
                          _resetPagination();
                        }),
                      ),
                    TxFilterPill(
                      label: 'With Receipt',
                      selected: _receiptsOnly,
                      onTap: () => setState(() {
                        _receiptsOnly = !_receiptsOnly;
                        _resetPagination();
                      }),
                    ),
                    const SizedBox(width: 4),
                    for (final opt in const [
                      'Newest',
                      'Oldest',
                      'Highest',
                      'Lowest',
                    ])
                      TxFilterPill(
                        label: 'Sort: $opt',
                        selected: _sortBy == opt,
                        onTap: () => setState(() {
                          _sortBy = opt;
                          _resetPagination();
                        }),
                      ),
                  ],
                ),
              ),
              if (categories.isNotEmpty) ...[
                const SizedBox(height: 7),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      TxFilterPill(
                        label: 'All Categories',
                        selected: _categoryFilterId == null,
                        onTap: () => setState(() {
                          _categoryFilterId = null;
                          _resetPagination();
                        }),
                      ),
                      for (final cat in categories)
                        TxFilterPill(
                          label: cat.name,
                          selected: _categoryFilterId == cat.id,
                          onTap: () => setState(() {
                            _categoryFilterId = cat.id;
                            _resetPagination();
                          }),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TxSummaryStrip(
                itemCount: filtered.length,
                totalSpent: totalSpent,
                totalIncome: totalIncome,
                symbol: symbol,
                hasActiveFilters: hasActiveFilters,
                onClear: () => setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                  _typeFilter = 'All';
                  _modeFilter = 'All';
                  _dateFilter = 'All Time';
                  _customRange = null;
                  _categoryFilterId = null;
                  _receiptsOnly = false;
                  _sortBy = 'Newest';
                  _resetPagination();
                }),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? TxEmptyState(hasActiveFilters: hasActiveFilters)
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 130),
                  itemCount: visibleCount + 1,
                  itemBuilder: (context, index) {
                    if (index == visibleCount) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            hasMore
                                ? 'Loading more... (${filtered.length - visibleCount} left)'
                                : 'Showing all ${filtered.length} transactions',
                            style: TextStyle(
                              fontSize: 12,
                              color: t.textMuted,
                              fontWeight:
                                  hasMore ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ),
                      );
                    }

                    final tx = filtered[index];
                    final dateLabel = _formatDateLabel(tx.date);
                    final showDateHeader =
                        (_sortBy == 'Newest' || _sortBy == 'Oldest') &&
                            (index == 0 ||
                                _formatDateLabel(filtered[index - 1].date) !=
                                    dateLabel);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (showDateHeader)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              4,
                              index == 0 ? 4 : 14,
                              4,
                              6,
                            ),
                            child: Text(
                              dateLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: t.textMuted,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TxHistoryTile(
                            tx: tx,
                            category: categoryById[tx.categoryId],
                            symbol: symbol,
                            attachmentCount: attachmentCounts[tx.id] ?? 0,
                            onTap: () =>
                                Navigator.of(context, rootNavigator: true).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    TransactionDetailScreen(transaction: tx),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}
