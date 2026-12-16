import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Luxcie', style: typography.headlineMedium),
              Semantics(
                header: true,
                child: Text('Home', style: typography.titleMedium),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
