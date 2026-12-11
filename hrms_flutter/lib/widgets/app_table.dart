import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'common.dart';

class Col<T> {
  const Col(this.label, this.cell, {this.flex = 10, this.sort});
  final String label;
  final Widget Function(T row) cell;
  final int flex;
  final Comparable<Object?> Function(T row)? sort;
}

class TableFilter<T> {
  const TableFilter(this.label, this.options, this.value);
  final String label;
  final List<String> options;
  final String Function(T row) value;
}

Widget textCell(String text) => Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);

/// Search, filter, sort and pagination over an in-memory list.
class AppTable<T> extends StatefulWidget {
  const AppTable({
    super.key,
    required this.title,
    required this.rows,
    required this.columns,
    required this.searchText,
    this.filters = const [],
    this.minWidth = 900,
    this.pageSize = 8,
    this.note,
    this.initialQuery = '',
  });

  final String title, initialQuery;
  final String? note;
  final List<T> rows;
  final List<Col<T>> columns;
  final List<TableFilter<T>> filters;
  final String Function(T row) searchText;
  final double minWidth;
  final int pageSize;

  @override
  State<AppTable<T>> createState() => _AppTableState<T>();
}

class _AppTableState<T> extends State<AppTable<T>> {
  late final TextEditingController _search = TextEditingController(text: widget.initialQuery);
  final _scroll = ScrollController();
  final Map<String, String> _selected = {};
  int? _sortColumn;
  bool _ascending = true;
  int _page = 0;

  @override
  void didUpdateWidget(AppTable<T> old) {
    super.didUpdateWidget(old);
    if (old.initialQuery != widget.initialQuery) _search.text = widget.initialQuery;
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<T> _visible() {
    final query = _search.text.trim().toLowerCase();
    final rows = widget.rows.where((r) {
      if (query.isNotEmpty && !widget.searchText(r).toLowerCase().contains(query)) return false;
      return widget.filters.every((f) => _selected[f.label] == null || f.value(r) == _selected[f.label]);
    }).toList();
    final i = _sortColumn;
    if (i != null && i < widget.columns.length) {
      final key = widget.columns[i].sort;
      if (key != null) rows.sort((a, b) => _ascending ? key(a).compareTo(key(b)) : key(b).compareTo(key(a)));
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final rows = _visible();
    final pages = math.max(1, (rows.length / widget.pageSize).ceil());
    final page = math.min(_page, pages - 1);
    final shown = rows.skip(page * widget.pageSize).take(widget.pageSize).toList();

    return AppCard(
      title: widget.title,
      note: widget.note,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: 260,
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() => _page = 0),
              decoration: const InputDecoration(hintText: 'Search', prefixIcon: Icon(Icons.search, size: 18)),
            ),
          ),
          for (final f in widget.filters)
            PopupMenuButton<String>(
              tooltip: 'Filter by ${f.label.toLowerCase()}',
              onSelected: (v) => setState(() {
                if (v.isEmpty) {
                  _selected.remove(f.label);
                } else {
                  _selected[f.label] = v;
                }
                _page = 0;
              }),
              itemBuilder: (_) => [
                const PopupMenuItem(value: '', child: Text('All')),
                for (final o in f.options) PopupMenuItem(value: o, child: Text(o)),
              ],
              child: Chip(label: Text('${f.label}: ${_selected[f.label] ?? 'All'}'), avatar: const Icon(Icons.filter_list, size: 16)),
            ),
        ]),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, box) {
          final width = math.max(widget.minWidth, box.maxWidth);
          return Scrollbar(
            controller: _scroll,
            child: SingleChildScrollView(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: width,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _row(
                    color: AppColors.background,
                    cells: [
                      for (var i = 0; i < widget.columns.length; i++)
                        InkWell(
                          onTap: widget.columns[i].sort == null
                              ? null
                              : () => setState(() {
                                    _ascending = _sortColumn == i ? !_ascending : true;
                                    _sortColumn = i;
                                  }),
                          child: Row(children: [
                            Flexible(child: Text(widget.columns[i].label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                            if (_sortColumn == i) Icon(_ascending ? Icons.arrow_upward : Icons.arrow_downward, size: 13),
                          ]),
                        ),
                    ],
                  ),
                  for (final r in shown)
                    _row(cells: [for (final c in widget.columns) Align(alignment: Alignment.centerLeft, child: c.cell(r))]),
                ]),
              ),
            ),
          );
        }),
        if (rows.isEmpty)
          EmptyState(
            title: 'No matching records',
            message: 'Try a different search or filter.',
            actionLabel: 'Clear filters',
            onAction: () => setState(() {
              _search.clear();
              _selected.clear();
            }),
          ),
        const SizedBox(height: 10),
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 12, children: [
          Text(
            rows.isEmpty ? '0 records' : 'Showing ${page * widget.pageSize + 1}-${page * widget.pageSize + shown.length} of ${rows.length} sample records',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(tooltip: 'Previous page', icon: const Icon(Icons.chevron_left), onPressed: page > 0 ? () => setState(() => _page = page - 1) : null),
            Text('${page + 1} / $pages'),
            IconButton(tooltip: 'Next page', icon: const Icon(Icons.chevron_right), onPressed: page < pages - 1 ? () => setState(() => _page = page + 1) : null),
          ]),
        ]),
      ]),
    );
  }

  Widget _row({required List<Widget> cells, Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(color: color, border: const Border(bottom: BorderSide(color: AppColors.border))),
      child: Row(children: [
        for (var i = 0; i < cells.length; i++)
          Expanded(flex: widget.columns[i].flex, child: Padding(padding: const EdgeInsets.only(right: 10), child: cells[i])),
      ]),
    );
  }
}
