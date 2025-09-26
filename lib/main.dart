import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';

void main() => runApp(const LiquidGlassCalculatorApp());

class LiquidGlassCalculatorApp extends StatelessWidget {
  const LiquidGlassCalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Liquid Glass Calculator',
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6EC7FF),
          brightness: Brightness.dark,
        ),
        fontFamily: 'SF Pro',
      ),
      home: const CalculatorScreen(),
    );
  }
}

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});
  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen>
    with SingleTickerProviderStateMixin {
  // --------- Estado & lógica ----------
  String _display = '0';
  double? _first;
  String? _op; // '+', '−', '×', '÷'
  bool _waitingSecond = false;

  void _inputDigit(String d) {
    setState(() {
      if (_waitingSecond) {
        _display = d;
        _waitingSecond = false;
      } else {
        _display = _display == '0' ? d : _display + d;
      }
    });
  }

  void _inputDecimal() {
    setState(() {
      if (_waitingSecond) {
        _display = '0.';
        _waitingSecond = false;
      } else if (!_display.contains('.')) {
        _display += '.';
      }
    });
  }

  void _clearAll() {
    setState(() {
      _display = '0';
      _first = null;
      _op = null;
      _waitingSecond = false;
    });
  }

  void _backspace() {
    setState(() {
      if (_waitingSecond) return;
      if (_display.length <= 1 || (_display.length == 2 && _display.startsWith('-'))) {
        _display = '0';
      } else {
        _display = _display.substring(0, _display.length - 1);
      }
    });
  }

  void _percent() {
    final v = double.tryParse(_display);
    if (v == null) return;
    _setDisplayFromDouble(v / 100.0);
  }

  void _setOperator(String op) {
    final curr = double.tryParse(_display);
    if (curr == null) return;
    setState(() {
      if (_op != null && !_waitingSecond) {
        _calculate();
      } else {
        _first = curr;
      }
      _op = op;
      _waitingSecond = true;
    });
  }

  void _calculate() {
    final second = double.tryParse(_display);
    if (_first == null || _op == null || second == null) return;
    double? res;
    switch (_op) {
      case '+':
        res = _first! + second;
        break;
      case '−':
      case '-':
        res = _first! - second;
        break;
      case '×':
        res = _first! * second;
        break;
      case '÷':
        if (second == 0) {
          setState(() {
            _display = 'Error';
            _first = null;
            _op = null;
            _waitingSecond = false;
          });
          return;
        }
        res = _first! / second;
        break;
    }
    if (res == null) return;
    _setDisplayFromDouble(res);
    setState(() {
      _first = res;
      _op = null;
      _waitingSecond = false;
    });
  }

  void _setDisplayFromDouble(double v) {
    var s = v.toStringAsFixed(10);
    s = s.replaceFirst(RegExp(r'\.?0+$'), '');
    _display = s;
  }

  // Fondo animado
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(seconds: 12))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final shortest = size.shortestSide;
    final bool isTablet = shortest >= 600;

    // Limitar ancho en desktop para que no “explote”
    final maxPanelWidth = isTablet ? 560.0 : 420.0;
    final padH = isTablet ? 32.0 : 16.0;
    final padV = isTablet ? 24.0 : 12.0;
    final displayHeight = isTablet ? 160.0 : 120.0;
    final displayFont = isTablet ? 64.0 : 48.0;
    final radius = isTablet ? 22.0 : 18.0;

    // 4x5 exacto (20 casillas). Sin ±. “00” ocupa el hueco 20.
    final keys = <String>[
      'AC','%','⌫','÷',
      '7','8','9','×',
      '4','5','6','−',
      '1','2','3','+',
      '0','00','.', '='
    ];

    return Scaffold(
      body: Stack(
        children: [
          _AnimatedLiquidBackground(controller: _ctrl),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxPanelWidth),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // DISPLAY
                      GlassContainer(
                        borderRadius: BorderRadius.circular(isTablet ? 28 : 24),
                        padding: EdgeInsets.all(isTablet ? 22 : 18),
                        clipBehavior: Clip.antiAlias,
                        child: SizedBox(
                          height: displayHeight,
                          child: Stack(
                            children: [
                              const _TopSpecularHighlight(),
                              Align(
                                alignment: Alignment.bottomRight,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.bottomRight,
                                  child: Text(
                                    _display,
                                    style: TextStyle(
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                      fontSize: displayFont,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1,
                                      color: Colors.white.withOpacity(0.96),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // TECLADO 4x5 (botones cuadrados y responsivos)
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, c) {
                            const cols = 4;
                            const spacing = 12.0;
                            const runSpacing = 12.0;

                            final cellW = (c.maxWidth - (cols - 1) * spacing) / cols;
                            final cellH = cellW; // cuadrados
                            final font = cellH * 0.38;

                            return GridView.builder(
                              physics: const BouncingScrollPhysics(),
                              padding: EdgeInsets.zero,
                              itemCount: keys.length,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                crossAxisSpacing: spacing,
                                mainAxisSpacing: runSpacing,
                                childAspectRatio: 1.0,
                              ),
                              itemBuilder: (_, i) {
                                final k = keys[i];
                                final isOp = ['÷','×','−','+','='].contains(k);
                                final isFunc = ['AC','%','⌫'].contains(k);

                                return SizedBox(
                                  width: cellW,
                                  height: cellH,
                                  child: GlassButton(
                                    label: k,
                                    radius: radius,
                                    fontSize: font,
                                    tint: isOp
                                        ? const Color(0xFF6EC7FF).withOpacity(0.25)
                                        : isFunc
                                            ? const Color(0xFFEAB0FF).withOpacity(0.20)
                                            : Colors.white.withOpacity(0.10),
                                    borderGradient: isOp
                                        ? const LinearGradient(colors: [
                                            Color(0xFF8EE1FF), Color(0xFF569DFF)
                                          ])
                                        : const LinearGradient(colors: [
                                            Color(0xFFFFFFFF), Color(0x80FFFFFF)
                                          ]),
                                    onTap: () => _handleTap(k),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleTap(String key) {
    switch (key) {
      case 'AC':
        _clearAll();
        break;
      case '⌫':
        _backspace();
        break;
      case '%':
        _percent();
        break;
      case '=':
        _calculate();
        break;
      case '+':
      case '−':
      case '×':
      case '÷':
        _setOperator(key);
        break;
      case '.':
        _inputDecimal();
        break;
      case '00':
        _inputDigit('0');
        _inputDigit('0');
        break;
      default:
        _inputDigit(key);
    }
  }
}

/// ------------------- Widgets de glass -------------------

class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    this.child,
    this.borderRadius = BorderRadius.zero,
    this.padding = EdgeInsets.zero,
    this.clipBehavior = Clip.none,
  });

  final Widget? child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      clipBehavior: clipBehavior,
      borderRadius: borderRadius,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withOpacity(0.12),
                  Colors.white.withOpacity(0.06),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(color: Colors.transparent),
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: GradientBoxBorder(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFFFFF), Color(0x80FFFFFF)],
                ),
                width: 1.2,
                borderRadius: borderRadius,
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.14),
                  blurRadius: 24,
                  spreadRadius: -8,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Padding(padding: padding, child: child),
          ),
        ],
      ),
    );
  }
}

class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.radius,
    required this.fontSize,
    required this.tint,
    required this.borderGradient,
  });

  final String label;
  final VoidCallback onTap;
  final double radius;
  final double fontSize;
  final Color tint;
  final Gradient borderGradient;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isOperator = ['÷', '×', '−', '+', '='].contains(widget.label);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 120),
        scale: _pressed ? 0.98 : 1.0,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.radius),
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      widget.tint,
                      Colors.white.withOpacity(0.06),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: const SizedBox.expand(),
              ),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.radius),
                  border: GradientBoxBorder(
                    gradient: widget.borderGradient,
                    width: 1.1,
                    borderRadius: BorderRadius.circular(widget.radius),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.topLeft,
                child: FractionallySizedBox(
                  widthFactor: 0.6,
                  heightFactor: 0.6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(_pressed ? 0.10 : 0.18),
                          Colors.white.withOpacity(0.0),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
              ),
              Center(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: widget.fontSize,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: isOperator ? Colors.white : Colors.white.withOpacity(0.92),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Borde gradiente compatible con BoxDecoration
class GradientBoxBorder extends BoxBorder {
  const GradientBoxBorder({
    required this.gradient,
    this.width = 1.0,
    this.borderRadius = BorderRadius.zero,
  });

  final Gradient gradient;
  final double width;
  final BorderRadius borderRadius;

  @override
  BorderSide get top => BorderSide(width: width, color: Colors.transparent);
  @override
  BorderSide get bottom => BorderSide(width: width, color: Colors.transparent);
  @override
  bool get isUniform => true;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(width);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final rrect = borderRadius.toRRect(rect);
    return Path()..addRRect(rrect);
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    final rrect = borderRadius.toRRect(rect.deflate(width));
    return Path()..addRRect(rrect);
  }

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    TextDirection? textDirection,
    BoxShape shape = BoxShape.rectangle,
    BorderRadius? borderRadius,
  }) {
    final r = (borderRadius ?? this.borderRadius).toRRect(rect);
    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas.drawRRect(r, paint);
  }

  @override
  ShapeBorder scale(double t) => GradientBoxBorder(
        gradient: gradient,
        width: width * t,
        borderRadius: borderRadius * t,
      );
}

/// Brillo superior del display
class _TopSpecularHighlight extends StatelessWidget {
  const _TopSpecularHighlight();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: FractionallySizedBox(
          widthFactor: 0.9,
          child: Container(
            height: 16,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(
                colors: [
                  Colors.white.withOpacity(0.25),
                  Colors.white.withOpacity(0.06),
                  Colors.transparent,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fondo animado líquido
class _AnimatedLiquidBackground extends StatelessWidget {
  const _AnimatedLiquidBackground({required this.controller});
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = controller.value;
        return CustomPaint(
          painter: _LiquidPainter(progress: t, base: base),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter({required this.progress, required this.base});
  final double progress;
  final ColorScheme base;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = RadialGradient(
        radius: 1.2,
        center: const Alignment(-0.3, -0.8),
        colors: [
          const Color(0xFF0B0E14),
          const Color(0xFF101622),
          const Color(0xFF0D1320),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);

    void blob(Offset c, double r, List<Color> colors) {
      final paint = Paint()
        ..shader = RadialGradient(colors: colors)
            .createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, paint);
    }

    final w = size.width;
    final h = size.height;
    final p1 = Offset(
      w * (0.2 + 0.05 * sin(progress * 2 * pi)),
      h * (0.25 + 0.04 * cos(progress * 2 * pi)),
    );
    final p2 = Offset(
      w * (0.85 + 0.04 * cos(progress * 2 * pi)),
      h * (0.20 + 0.05 * sin(progress * 2 * pi)),
    );
    final p3 = Offset(
      w * (0.6 + 0.05 * sin(progress * 2 * pi + 1)),
      h * (0.85 + 0.03 * cos(progress * 2 * pi + 1)),
    );

    blob(p1, w * 0.40, [const Color(0xFF6EC7FF).withOpacity(0.22), Colors.transparent]);
    blob(p2, w * 0.35, [const Color(0xFFEAB0FF).withOpacity(0.22), Colors.transparent]);
    blob(p3, w * 0.45, [const Color(0xFF66FFDA).withOpacity(0.18), Colors.transparent]);

    final veil = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white.withOpacity(0.04), Colors.transparent],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, veil);
  }

  @override
  bool shouldRepaint(covariant _LiquidPainter old) =>
      old.progress != progress || old.base != base;
}
