import 'package:flutter/widgets.dart';

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Color(0xFFFFFFFF),
        child: Center(
          child: Text(
            'Hello World!',
            style: TextStyle(color: Color(0xFF000000)),
          ),
        ),
      ),
    );
  }
}
