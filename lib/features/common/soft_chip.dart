import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class SoftChip extends StatelessWidget {
  const SoftChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: true,
      checkmarkColor: colors.chipOnSelected,
      backgroundColor: colors.chipFill,
      selectedColor: colors.chipSelected,
      side: BorderSide(color: selected ? colors.chipSelectedBorder : colors.chipBorder, width: selected ? 1.4 : 1),
      labelStyle: TextStyle(
        color: selected ? colors.chipOnSelected : colors.ink,
        fontSize: 13,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }
}
