import 'package:luxcie/features/spaces/domain/local_context.dart' as domain;
import 'package:material_ui/material_ui.dart';

class VisibilityIcon extends StatelessWidget {
  const VisibilityIcon(this.visibility, {super.key});

  final domain.Visibility visibility;

  @override
  Widget build(BuildContext context) {
    final shared = visibility == domain.Visibility.shared;
    return Icon(
      shared ? Icons.people_outline : Icons.lock_outline,
      size: 16,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      semanticLabel: shared ? 'Shared' : 'Private',
    );
  }
}
