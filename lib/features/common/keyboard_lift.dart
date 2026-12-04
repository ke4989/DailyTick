import 'package:material_ui/material_ui.dart';

/// Lifts [child] with the keyboard without rebuilding it on each inset change.
class KeyboardLift extends StatelessWidget {
  const KeyboardLift({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: child,
    );
  }
}
