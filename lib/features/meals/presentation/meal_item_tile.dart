import 'package:material_ui/material_ui.dart';

import '../../../shared/format.dart';
import '../../foods/domain/nutrition.dart';
import '../data/meals_repository.dart';

/// „150 g“ oder „2 × Ei (100 g)“.
String describeItemAmount(MealItemDraft item) {
  final unit = item.unit;
  final base = item.food.baseUnit;
  if (unit == null) return '${formatDecimal(item.grams)} $base';
  return '${formatDecimal(item.unitCount ?? 1)} × ${unit.name} '
      '(${formatDecimal(item.grams)} $base)';
}

/// Eine Zeile für einen Bestandteil einer Mahlzeit.
class MealItemTile extends StatelessWidget {
  const MealItemTile({super.key, required this.item, this.onTap});

  final MealItemDraft item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(item.food.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(describeItemAmount(item)),
      trailing: Text('${formatWhole(item.nutrition.kcal)} kcal'),
      onTap: onTap,
    );
  }
}

/// „520 kcal · 32 g Eiweiß · 60 g KH · 14 g Fett“
String describeNutrition(Nutrition n) =>
    '${formatWhole(n.kcal)} kcal · ${formatWhole(n.protein)} g Eiweiß · '
    '${formatWhole(n.carbs)} g KH · ${formatWhole(n.fat)} g Fett';
