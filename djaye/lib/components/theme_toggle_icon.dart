import 'package:djaye/components/glassmorphic_container.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:djaye/providers/theme_provider.dart';

class ThemeToggleIcon extends StatelessWidget {
  const ThemeToggleIcon({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    
    return GlassmorphicContainer(
      width: 50,
      height: 50,
      borderRadius: 25,
      blur: 10,
      opacity: 0.1,
      child: IconButton(
        icon: AnimatedSwitcher(
          duration: Duration(milliseconds: 300),
          transitionBuilder: (Widget child, Animation<double> animation) {
            return RotationTransition(
              turns: animation,
              child: FadeTransition(
                opacity: animation,
                child: child,
              ),
            );
          },
          child: Icon(
            themeProvider.isDarkMode 
                ? Icons.light_mode 
                : Icons.dark_mode,
            key: ValueKey(themeProvider.isDarkMode),
            color: Theme.of(context).iconTheme.color,
          ),
        ),
        onPressed: () {
          themeProvider.toggleTheme();
        },
      ),
    );
  }
}
