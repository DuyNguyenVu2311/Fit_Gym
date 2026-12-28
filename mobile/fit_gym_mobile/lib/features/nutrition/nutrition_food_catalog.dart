import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'nutrition_models.dart';

enum _FoodSortMode { az, proteinDesc, priceAsc }

class _FoodCategoryMeta {
  const _FoodCategoryMeta({
    required this.code,
    required this.label,
    required this.icon,
  });

  final String code;
  final String label;
  final IconData icon;
}

class _CatalogEntry {
  const _CatalogEntry({
    required this.item,
    required this.normalizedName,
    required this.shortName,
    required this.sellerCount,
  });

  final NutritionPriceModel item;
  final String normalizedName;
  final String shortName;
  final int sellerCount;
}

class NutritionFoodCatalog extends StatefulWidget {
  const NutritionFoodCatalog({
    super.key,
    required this.prices,
    required this.error,
    required this.onRetry,
    required this.onEditPrice,
  });

  final List<NutritionPriceModel> prices;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<NutritionPriceModel> onEditPrice;

  static const categories = <_FoodCategoryMeta>[
    _FoodCategoryMeta(
      code: 'ALL',
      label: 'Tất cả',
      icon: LucideIcons300.layoutGrid,
    ),
    _FoodCategoryMeta(
      code: 'ThitCa',
      label: 'Thịt & Cá',
      icon: LucideIcons300.beef,
    ),
    _FoodCategoryMeta(
      code: 'TrungSuaDau',
      label: 'Trứng, Sữa & Đậu',
      icon: LucideIcons300.egg,
    ),
    _FoodCategoryMeta(
      code: 'TinhBot',
      label: 'Tinh bột',
      icon: LucideIcons300.wheat,
    ),
    _FoodCategoryMeta(
      code: 'RauCu',
      label: 'Rau củ',
      icon: LucideIcons300.salad,
    ),
    _FoodCategoryMeta(
      code: 'TraiCay',
      label: 'Trái cây',
      icon: LucideIcons300.apple,
    ),
    _FoodCategoryMeta(
      code: 'ChatBeoHat',
      label: 'Chất béo & Hạt',
      icon: LucideIcons300.droplet,
    ),
  ];

  static String categoryLabel(String code) {
    for (final cat in categories) {
      if (cat.code == code) return cat.label;
    }
    return 'Khác';
  }

  /// Extracts a concise lowercase name for contextual nutrient highlight
  /// (e.g. "Ức gà phi lê không da, sống" -> "ức gà phi lê").
  static String shortFoodLabel(String fullName) {
    final beforeComma = fullName.split(',').first.trim();
    final beforeParen = beforeComma.split('(').first.trim();
    final base = beforeParen.isEmpty ? fullName.trim() : beforeParen;
    final words = base.split(RegExp(r'\s+'));
    final clipped = words.length > 4 ? words.take(4).join(' ') : base;
    return clipped.toLowerCase();
  }

  static String primaryHighlightText(
    NutritionPriceModel item,
    String shortName,
  ) {
    String fmt1(double v) => fitKg((v * 10).round() / 10);
    return switch (item.category) {
      'ThitCa' ||
      'TrungSuaDau' => '${fmt1(item.proteinPer100g)}g đạm / 100g $shortName',
      'TinhBot' => '${fmt1(item.carbPer100g)}g tinh bột / 100g $shortName',
      'RauCu' =>
        '${fmt1(item.fiberPer100g)}g xơ · ${fitNumber(item.potassiumPer100g)}mg kali / 100g',
      'TraiCay' =>
        '${fmt1(item.carbPer100g)}g tinh bột · ${fitNumber(item.potassiumPer100g)}mg kali / 100g',
      'ChatBeoHat' => '${fmt1(item.fatPer100g)}g chất béo / 100g $shortName',
      _ => '${fitNumber(item.kcalPer100g)} kcal / 100g $shortName',
    };
  }

  @override
  State<NutritionFoodCatalog> createState() => _NutritionFoodCatalogState();
}

class _NutritionFoodCatalogState extends State<NutritionFoodCatalog> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'ALL';
  _FoodSortMode _sortMode = _FoodSortMode.az;
  String _normalizedQuery = '';

  late List<_CatalogEntry> _entries;
  late Map<String, int> _categoryCounts;

  @override
  void initState() {
    super.initState();
    _rebuildEntries();
  }

  @override
  void didUpdateWidget(covariant NutritionFoodCatalog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.prices, widget.prices)) {
      _rebuildEntries();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _rebuildEntries() {
    // Deduplicate by foodId: prefer memberOverride, then lowest price per 100g.
    final grouped = <int, List<NutritionPriceModel>>{};
    for (final item in widget.prices) {
      grouped.putIfAbsent(item.foodId, () => <NutritionPriceModel>[]).add(item);
    }

    final entries = <_CatalogEntry>[];
    final counts = <String, int>{'ALL': grouped.length};

    for (final group in grouped.values) {
      NutritionPriceModel best = group.first;
      for (final candidate in group.skip(1)) {
        if (candidate.memberOverride && !best.memberOverride) {
          best = candidate;
          continue;
        }
        if (best.memberOverride && !candidate.memberOverride) continue;
        final bestP = best.pricePer100g;
        final candP = candidate.pricePer100g;
        if (bestP == null && candP != null) {
          best = candidate;
        } else if (bestP != null && candP != null && candP < bestP) {
          best = candidate;
        }
      }
      counts[best.category] = (counts[best.category] ?? 0) + 1;
      entries.add(
        _CatalogEntry(
          item: best,
          normalizedName: normalizeVietnameseSearch(best.foodName),
          shortName: NutritionFoodCatalog.shortFoodLabel(best.foodName),
          sellerCount: group.length,
        ),
      );
    }

    _entries = entries;
    _categoryCounts = counts;
  }

  List<_CatalogEntry> _filteredEntries() {
    final list = _entries.where((entry) {
      if (_selectedCategory != 'ALL' &&
          entry.item.category != _selectedCategory) {
        return false;
      }
      if (_normalizedQuery.isNotEmpty &&
          !entry.normalizedName.contains(_normalizedQuery)) {
        return false;
      }
      return true;
    }).toList();

    switch (_sortMode) {
      case _FoodSortMode.az:
        list.sort((a, b) => a.item.foodName.compareTo(b.item.foodName));
      case _FoodSortMode.proteinDesc:
        list.sort((a, b) {
          final cmp = b.item.proteinPer100g.compareTo(a.item.proteinPer100g);
          return cmp != 0 ? cmp : a.item.foodName.compareTo(b.item.foodName);
        });
      case _FoodSortMode.priceAsc:
        list.sort((a, b) {
          final pa = a.item.pricePer100g;
          final pb = b.item.pricePer100g;
          if (pa == null && pb == null) {
            return a.item.foodName.compareTo(b.item.foodName);
          }
          if (pa == null) return 1;
          if (pb == null) return -1;
          final cmp = pa.compareTo(pb);
          return cmp != 0 ? cmp : a.item.foodName.compareTo(b.item.foodName);
        });
    }
    return list;
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _normalizedQuery = '';
      _selectedCategory = 'ALL';
      _sortMode = _FoodSortMode.az;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.error != null) {
      return FitCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.error!,
              style: FitText.body14.copyWith(color: FitColors.negative),
            ),
            const SizedBox(height: 10),
            FitButton(
              label: 'Thử lại',
              kind: FitButtonKind.ghost,
              onPressed: widget.onRetry,
            ),
          ],
        ),
      );
    }

    if (_entries.isEmpty) {
      return const FitCard(
        child: FitEmptyState(
          icon: Icons.shopping_basket_outlined,
          message: 'Chưa có dữ liệu thực phẩm',
        ),
      );
    }

    final visible = _filteredEntries();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('food-search-input'),
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onChanged: (value) => setState(
            () => _normalizedQuery = normalizeVietnameseSearch(value),
          ),
          decoration: InputDecoration(
            hintText: 'Tìm thực phẩm (vd: uc ga)',
            prefixIcon: const Icon(
              LucideIcons300.search,
              size: 18,
              color: FitColors.t2,
            ),
            suffixIcon: _normalizedQuery.isEmpty
                ? null
                : IconButton(
                    key: const Key('food-search-clear'),
                    tooltip: 'Xóa từ khóa',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _normalizedQuery = '');
                    },
                  ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final cat in NutritionFoodCatalog.categories) ...[
                _categoryChip(cat, _categoryCounts[cat.code] ?? 0),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${visible.length} thực phẩm · /100g sống',
              style: FitText.label12,
            ),
            const SizedBox(width: 2),
            _sortChip(
              key: const Key('food-sort-az'),
              label: 'A–Z',
              mode: _FoodSortMode.az,
            ),
            _sortChip(
              key: const Key('food-sort-protein'),
              label: 'Giàu đạm',
              mode: _FoodSortMode.proteinDesc,
            ),
            _sortChip(
              key: const Key('food-sort-price'),
              label: 'Giá rẻ',
              mode: _FoodSortMode.priceAsc,
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (visible.isEmpty)
          FitCard(
            child: Column(
              children: [
                const FitEmptyState(
                  icon: Icons.search_off_rounded,
                  message: 'Không tìm thấy thực phẩm phù hợp.',
                ),
                const SizedBox(height: 8),
                FitButton(
                  key: const Key('food-clear-filters'),
                  label: 'Xóa bộ lọc',
                  kind: FitButtonKind.ghost,
                  onPressed: _clearFilters,
                ),
              ],
            ),
          )
        else
          FitCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                for (final (index, entry) in visible.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  // Only the rows on the first screen slide in with a new category.
                  if (index < 10)
                    FitRun(
                      key: ValueKey('$_selectedCategory ${entry.item.foodId}'),
                      to: 1,
                      delay: index * 0.05,
                      seconds: 0.3,
                      builder: (context, p, row) => Opacity(
                        opacity: p,
                        child: Transform.translate(
                          offset: Offset(20 * (1 - p), 0),
                          child: row,
                        ),
                      ),
                      child: _foodRow(entry),
                    )
                  else
                    _foodRow(entry),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _categoryChip(_FoodCategoryMeta cat, int count) {
    final selected = _selectedCategory == cat.code;
    return Semantics(
      button: true,
      selected: selected,
      label: '${cat.label}, $count thực phẩm',
      excludeSemantics: true,
      onTap: () => setState(() => _selectedCategory = cat.code),
      child: FitHapticPress(
        key: Key('food-cat-${cat.code}'),
        enabled: true,
        onTap: () => setState(() => _selectedCategory = cat.code),
        builder: (context, pressed) => Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? FitColors.accent
                : pressed
                ? FitColors.raised
                : FitColors.card,
            borderRadius: BorderRadius.circular(FitRadius.pill),
            border: Border.all(
              color: selected ? FitColors.accent : FitColors.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                cat.icon,
                size: 15,
                color: selected ? FitColors.onAccent : FitColors.accent,
              ),
              const SizedBox(width: 6),
              Text(
                '${cat.label} ($count)',
                style: FitText.caption13.copyWith(
                  color: selected ? FitColors.onAccent : FitColors.t1,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sortChip({
    required Key key,
    required String label,
    required _FoodSortMode mode,
  }) {
    final selected = _sortMode == mode;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Sắp xếp $label',
      excludeSemantics: true,
      onTap: () => setState(() => _sortMode = mode),
      child: FitHapticPress(
        key: key,
        enabled: true,
        onTap: () => setState(() => _sortMode = mode),
        builder: (context, pressed) => Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? FitColors.accentSoft
                : pressed
                ? FitColors.raised
                : FitColors.card,
            borderRadius: BorderRadius.circular(FitRadius.chip),
            border: Border.all(
              color: selected ? FitColors.accent : FitColors.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: FitText.label12.copyWith(
                  color: selected ? FitColors.accent : FitColors.t2,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _foodRow(_CatalogEntry entry) {
    final item = entry.item;
    final priceVnd = item.priceVnd;
    final weight = item.packageWeightGram;
    final highlight = NutritionFoodCatalog.primaryHighlightText(
      item,
      entry.shortName,
    );

    return Semantics(
      button: true,
      label: 'Sửa giá ${item.foodName}',
      excludeSemantics: true,
      onTap: () => widget.onEditPrice(item),
      child: InkWell(
        key: Key('price-edit-${item.foodId}'),
        onTap: () => widget.onEditPrice(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.foodName,
                      style: FitText.body14.copyWith(
                        color: FitColors.t1,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      highlight,
                      style: FitText.caption13.copyWith(
                        color: FitColors.accent,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FitRollText(
                    priceVnd == null ? 'Chưa có giá' : fitMoney(priceVnd),
                    style: FitText.number(
                      18,
                      color: priceVnd == null ? FitColors.t3 : FitColors.t1,
                    ),
                  ),
                  if (weight != null)
                    Text('/ ${fitNumber(weight)}g', style: FitText.label12),
                ],
              ),
              const SizedBox(width: 4),
              const Icon(
                LucideIcons300.chevronRight,
                size: 16,
                color: FitColors.t3,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
