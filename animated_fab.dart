// lib/widgets/animated_fab.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// A data class to hold information for each menu item
class FabMenuItem {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  FabMenuItem({required this.label, required this.icon, required this.onPressed});
}

class AnimatedFab extends StatefulWidget {
  final List<FabMenuItem> menuItems;
  const AnimatedFab({super.key, required this.menuItems});

  @override
  State<AnimatedFab> createState() => _AnimatedFabState();
}

class _AnimatedFabState extends State<AnimatedFab> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _isOpen = !_isOpen;
      if (_isOpen) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        // Dimmed background overlay when the menu is open
        if (_isOpen)
          GestureDetector(
            onTap: _toggle,
            child: Container(
              color: Colors.black.withOpacity(0.4),
            ),
          ),
        // The menu items that appear above the button
        ..._buildMenuItems(),
        // The main floating action button
        FloatingActionButton(
          onPressed: _toggle,
          backgroundColor: Colors.red.shade700,
          tooltip: 'Shortcuts',
          elevation: 4.0,
          child: AnimatedIcon(
            icon: AnimatedIcons.menu_close,
            progress: _controller,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildMenuItems() {
    return List.generate(widget.menuItems.length, (index) {
      final item = widget.menuItems[index];
      final double bottom = 80.0 + (index * 65.0);
      return Positioned(
        bottom: bottom,
        right: 16.0,
        child: ScaleTransition(
          scale: CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
          child: FadeTransition(
            opacity: _controller,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                    child: Text(item.label, style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                FloatingActionButton.small(
                  heroTag: 'fab_menu_item_$index',
                  onPressed: () {
                    _toggle();
                    item.onPressed();
                  },
                  child: Icon(item.icon),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}