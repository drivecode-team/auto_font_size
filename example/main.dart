import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 200,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  height: 140,
                  child: AutoSizeText(
                    'This string will be automatically resized to fit in two '
                    'lines.',
                    style: TextStyle(fontSize: 30),
                    maxLines: 2,
                  ),
                ),
                // Both labels get the size that the longer one needs.
                AutoSizeGroupBuilder(
                  builder: (context, group) => Row(
                    children: [
                      Expanded(
                        child: AutoSizeText(
                          'Short',
                          group: group,
                          style: const TextStyle(fontSize: 30),
                          maxLines: 1,
                        ),
                      ),
                      Expanded(
                        child: AutoSizeText(
                          'A longer label',
                          group: group,
                          style: const TextStyle(fontSize: 30),
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
