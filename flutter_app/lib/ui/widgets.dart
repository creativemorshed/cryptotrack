import 'package:flutter/material.dart';
import 'theme.dart';

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  const Pill(this.text, this.color, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(99)),
        child: Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
      );
}

class CoinAvatar extends StatelessWidget {
  final String image;
  final String symbol;
  final Color color;
  final double size;
  const CoinAvatar({super.key, required this.image, required this.symbol, required this.color, this.size = 40});
  @override
  Widget build(BuildContext context) {
    final letter = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(symbol.isEmpty ? '?' : symbol[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.black87)),
    );
    if (image.isEmpty) return letter;
    return ClipOval(
      child: Image.network(image, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => letter),
    );
  }
}

class SheetFrame extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const SheetFrame({super.key, required this.title, required this.children});
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: p.line, borderRadius: BorderRadius.circular(4)))),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

class Labeled extends StatelessWidget {
  final String label;
  final Widget child;
  const Labeled(this.label, this.child, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6, left: 2),
            child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: pal(context).sub)),
          ),
          child,
        ]),
      );
}

Future<void> toast(BuildContext context, String msg) async {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 4)));
}
