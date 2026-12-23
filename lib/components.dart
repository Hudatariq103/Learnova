part of 'main.dart';

class C {
  static const bg = Color(0xFF0B0C0D);
  static const panel = Color(0xFF1C1D1F);
  static const ink = Color(0xFFF7F6F0);
  static const muted = Color(0xFFBABDBB);
  static const green = Color(0xFF8BD397);
  static const gold = Color(0xFFE8DC73);
  static const lavender = Color(0xFF24262A);
  static const mint = Color(0xFF1B3328);
  static const yellow = Color(0xFF37331F);
  static const purple = green;
  static const accent = gold;
  static const line = Color(0xFF373B3D);
  static const error = Color(0xFFFF998C);
  static const errorBg = Color(0xFF402225);
}

/// Opens [page]. If [need] is given, the page is protected: the user must be
/// signed in AND have that permission (authorization check).
void push(BuildContext context, Widget page, {Permission? need}) {
  if (need != null) {
    final auth = AuthService.instance;
    if (!auth.isSignedIn) {
      demo(context, 'Your session has ended. Please sign in again.');
      return;
    }
    if (!auth.can(need)) {
      demo(context, 'You do not have permission to do this.');
      return;
    }
    page = RequireAuth(permission: need, child: page);
  }
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

/// Goes to the dashboard and clears the back history. Only works when
/// signed in, so the dashboard can never be opened without logging in.
void home(BuildContext context) {
  if (!AuthService.instance.isSignedIn) {
    demo(context, 'Please sign in first.');
    return;
  }
  Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
          builder: (_) => const RequireAuth(child: MainShell())),
      (_) => false);
}

/// Back to the welcome screen with no history (used after sign out).
void welcome(BuildContext context) => Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
    (_) => false);
void demo(BuildContext context,
    [String message = 'UI preview only — backend will be added later.']) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, style: TextStyle(color: C.ink.tone(context))),
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.panel.tone(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))));
}

void sheet(BuildContext context, Widget child) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            22, 0, 22, 22 + MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(child: child)));
void confirm(BuildContext context, String title, String message,
        [VoidCallback? onConfirm]) =>
    showDialog<void>(
        context: context,
        builder: (ctx) =>
            AlertDialog(title: Text(title), content: Text(message, style: TextStyle(color: C.ink.tone(context))), actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Back')),
              FilledButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    onConfirm == null ? demo(context) : onConfirm();
                  },
                  child: const Text('Confirm'))
            ]));

/// Centres the page content. With [wide], tablets and desktops get a wider
/// page where neighbouring cards sit side by side; phones keep one column.
class PageBody extends StatelessWidget {
  final List<Widget> children;
  final bool scroll, wide;
  const PageBody(
      {super.key,
      required this.children,
      this.scroll = true,
      this.wide = false});

  /// Puts cards that follow each other into rows of two.
  static List<Widget> _pairCards(List<Widget> items) {
    bool isCard(int i) =>
        i < items.length && (items[i] is SoftCard || items[i] is PhotoBanner);
    final result = <Widget>[];
    var i = 0;
    while (i < items.length) {
      if (!isCard(i) || !isCard(i + 1)) {
        result.add(items[i++]);
        continue;
      }
      while (isCard(i)) {
        final second = isCard(i + 1) ? items[i + 1] : const SizedBox.shrink();
        result.add(IntrinsicHeight(
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              Expanded(child: items[i]),
              const SizedBox(width: 12),
              Expanded(child: second)
            ])));
        i += isCard(i + 1) ? 2 : 1;
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) => wide
      ? LayoutBuilder(builder: (_, box) => _page(box.maxWidth >= 700))
      : _page(false);

  Widget _page(bool twoColumns) {
    final children = twoColumns ? _pairCards(this.children) : this.children;
    final content = Center(
        child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: twoColumns ? 1000 : 560),
            child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: children))));
    return scroll ? SingleChildScrollView(child: content) : content;
  }
}

class ScreenFrame extends StatelessWidget {
  final List<Widget> children;
  final Widget? action;
  final bool wide;
  const ScreenFrame(
      {super.key, required this.children, this.action, this.wide = false});
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          leading: IconButton(
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back_rounded)),
          actions: action == null
              ? const [SizedBox(width: 8)]
              : [action!, const SizedBox(width: 8)]),
      body: SafeArea(
          top: false, child: PageBody(wide: wide, children: children)));
}

class Heading extends StatelessWidget {
  final String title, subtitle;
  const Heading(this.title, [this.subtitle = '', Key? key]) : super(key: key);
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(
                fontSize: 35,
                height: 1.1,
                fontWeight: FontWeight.w600,
                letterSpacing: -1.2)),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(subtitle,
              style:
                  TextStyle(color: C.muted.tone(context), fontSize: 13.5, height: 1.5))
        ]
      ]));
}

class SectionTitle extends StatelessWidget {
  final String title;
  const SectionTitle(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(top: 17, bottom: 10),
      child: Text(title,
          style: const TextStyle(
              fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -.3)));
}

class SoftCard extends StatelessWidget {
  final Color color;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  const SoftCard(
      {super.key,
      this.color = C.panel,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
          color: color.tone(context),
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
              hoverColor: C.green.tone(context).withAlpha(19), splashColor: C.green.tone(context).withAlpha(38),
              onTap: onTap, child: Padding(padding: padding, child: child))));
}

class RoundIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final VoidCallback? onTap;
  const RoundIcon(this.icon,
      {super.key, this.color = C.panel, this.size = 44, this.onTap});
  @override
  Widget build(BuildContext context) => Material(
      color: color.tone(context),
      shape: const CircleBorder(),
      child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, color: C.ink.tone(context), size: size * .49))));
}

class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final IconData icon;
  final Color color;
  final bool loading;
  const PrimaryButton(this.text, this.onTap,
      {super.key,
      this.icon = Icons.arrow_forward_rounded,
      this.color = C.green,
      this.loading = false});
  @override
  Widget build(BuildContext context) => SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
          onPressed: loading ? null : onTap,
          style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: color.computeLuminance() > .4 ? C.bg : C.ink,
              disabledBackgroundColor: color.withAlpha(150),
              disabledForegroundColor: C.panel,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 20)),
          child: Row(children: [
            const SizedBox(width: 22),
            Expanded(
                child: Text(text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700))),
            loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.4, color: C.panel))
                : Icon(icon, size: 20)
          ])));
}

class SmallButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const SmallButton(this.text, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) => FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
          backgroundColor: C.green,
          foregroundColor: C.bg,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
      child: Text(text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)));
}

class LabelField extends StatefulWidget {
  final String label, hint;
  final IconData? icon;
  final bool password;
  final TextInputType? keyboard;
  final String? initial;
  final int lines;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final List<TextInputFormatter>? formatters;
  final TextInputAction? action;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofill;
  final bool enabled;
  const LabelField(this.label, this.hint,
      {super.key,
      this.icon,
      this.password = false,
      this.keyboard,
      this.initial,
      this.lines = 1,
      this.controller,
      this.validator,
      this.formatters,
      this.action,
      this.onChanged,
      this.onSubmitted,
      this.autofill,
      this.enabled = true});
  @override
  State<LabelField> createState() => _LabelFieldState();
}

class _LabelFieldState extends State<LabelField> {
  bool hidden = true;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.label,
            style: TextStyle(
                fontWeight: FontWeight.w600, fontSize: 12, color: C.muted.tone(context))),
        const SizedBox(height: 6),
        TextFormField(
            controller: widget.controller,
            initialValue: widget.controller == null ? widget.initial : null,
            validator: widget.validator,
            inputFormatters: widget.formatters,
            textInputAction: widget.action,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onSubmitted,
            autofillHints: widget.autofill,
            enabled: widget.enabled,
            autocorrect: !widget.password,
            enableSuggestions: !widget.password,
            obscureText: widget.password && hidden,
            maxLines: widget.password ? 1 : widget.lines,
            keyboardType: widget.keyboard,
            decoration: InputDecoration(
                hintText: widget.hint,
                prefixIcon:
                    widget.icon == null ? null : Icon(widget.icon, size: 20),
                suffixIcon: widget.password
                    ? IconButton(
                        onPressed: () => setState(() => hidden = !hidden),
                        icon: Icon(
                            hidden
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20))
                    : null))
      ]));
}

class SelectField extends StatefulWidget {
  final String label;
  final List<String> options;
  final String? initial;
  final ValueChanged<String?>? onChanged;
  final FormFieldValidator<String>? validator;
  const SelectField(this.label, this.options,
      {super.key, this.initial, this.onChanged, this.validator});
  @override
  State<SelectField> createState() => _SelectFieldState();
}

class _SelectFieldState extends State<SelectField> {
  String? selected;
  @override
  void initState() {
    super.initState();
    selected = widget.initial ?? widget.options.first;
  }

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.label,
            style: TextStyle(
                fontSize: 12, color: C.muted.tone(context), fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
            initialValue: selected,
            isExpanded: true,
            decoration: const InputDecoration(),
            items: widget.options
                .map((x) => DropdownMenuItem(
                    value: x,
                    child: Text(x,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14))))
                .toList(),
            validator: widget.validator,
            onChanged: (v) {
              setState(() => selected = v);
              widget.onChanged?.call(v);
            })
      ]));
}

class SearchBox extends StatelessWidget {
  final String hint;
  final VoidCallback? filter;
  final ValueChanged<String>? onChanged;
  const SearchBox(this.hint, {super.key, this.filter, this.onChanged});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
          onChanged: onChanged,
          decoration: InputDecoration(
              hintText: hint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: filter == null
                  ? null
                  : IconButton(
                      onPressed: filter,
                      icon: const Icon(Icons.tune_rounded)))));
}

class PillTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChange;
  const PillTabs(this.labels, this.selected, this.onChange, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
          children: List.generate(
              labels.length,
              (i) => Expanded(
                  child: Padding(
                      padding: EdgeInsets.only(
                          right: i == labels.length - 1 ? 0 : 6),
                      child: Material(
                          color: i == selected ? C.gold : C.panel.tone(context),
                          shape: const StadiumBorder(),
                          child: InkWell(
                              borderRadius: BorderRadius.circular(40),
                              onTap: () => onChange(i),
                              child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12, horizontal: 3),
                                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(labels[i],
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: i == selected
                                              ? C.bg
                                              : C.ink.tone(context))))))))))));
}

class Tag extends StatelessWidget {
  final String text;
  final Color color;
  const Tag(this.text, {super.key, this.color = C.lavender});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration:
          BoxDecoration(color: color.tone(context), borderRadius: BorderRadius.circular(40)),
      child: Text(text,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)));
}

class Avatar extends StatelessWidget {
  final String initials;
  final Color color;
  final double size;
  const Avatar(this.initials,
      {super.key, this.color = C.lavender, this.size = 52});
  @override
  Widget build(BuildContext context) => CircleAvatar(
      radius: size / 2,
      backgroundColor: color.tone(context),
      child: Text(initials,
          style: TextStyle(
              color: C.ink.tone(context),
              fontWeight: FontWeight.w800,
              fontSize: size * .28)));
}

class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 90});
  @override
  Widget build(BuildContext context) => SizedBox(
      width: size, height: size, child: CustomPaint(painter: _LogoPainter()));
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final p = Paint()
      ..color = C.purple
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final book = Path()
      ..moveTo(50, 85)
      ..cubicTo(37, 74, 22, 72, 10, 74)
      ..lineTo(10, 41)
      ..quadraticBezierTo(31, 36, 50, 49)
      ..quadraticBezierTo(69, 36, 90, 41)
      ..lineTo(90, 74)
      ..cubicTo(78, 72, 63, 74, 50, 85)
      ..close();
    canvas.drawPath(book, p);
    canvas.drawLine(const Offset(50, 49), const Offset(50, 83), p);
    p.color = const Color(0xFFFFC64D);
    canvas.drawLine(const Offset(50, 10), const Offset(50, 24), p);
    canvas.drawLine(const Offset(26, 19), const Offset(33, 29), p);
    canvas.drawLine(const Offset(74, 19), const Offset(67, 29), p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class InfoLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const InfoLine(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(children: [
        Icon(icon, size: 17, color: C.muted.tone(context)),
        const SizedBox(width: 9),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13)))
      ]));
}

/// Red box that shows an error from the auth service (e.g. wrong password).
class ErrorBanner extends StatelessWidget {
  final String? message;
  const ErrorBanner(this.message, {super.key});
  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
                color: C.errorBg.tone(context), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              Icon(Icons.error_outline_rounded, color: C.error.tone(context), size: 20),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(message!,
                      style: TextStyle(
                          color: C.error.tone(context),
                          fontSize: 13,
                          fontWeight: FontWeight.w600)))
            ])));
  }
}

class StudyPhoto extends StatelessWidget {
  final String name;
  final double height;
  final double? width;
  const StudyPhoto(this.name, {super.key, required this.height, this.width});
  @override
  Widget build(BuildContext context) => ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Image.asset('assets/images/$name.jpg',
          height: height,
          width: width ?? double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, error, stack) => Container(
              height: height,
              width: width,
              color: C.lavender.tone(context),
              child: const Icon(Icons.menu_book_outlined))));
}

class PhotoBanner extends StatelessWidget {
  final String title, subtitle, photo;
  final Color color;
  final VoidCallback? onTap;
  const PhotoBanner(this.title, this.subtitle, this.photo,
      {super.key, this.color = C.lavender, this.onTap});
  @override
  Widget build(BuildContext context) => SoftCard(
      color: photo == 'swap' ? C.gold : C.green,
      onTap: onTap,
      padding: const EdgeInsets.all(20),
      child: Row(children: [
        Expanded(flex: 5, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: C.bg, fontSize: 24,
              height: 1.08, letterSpacing: -.8, fontWeight: FontWeight.w700)),
          const SizedBox(height: 9),
          Text(subtitle, style: const TextStyle(fontSize: 13, color: C.bg)),
          if (onTap != null) ...[
            const SizedBox(height: 16),
            const RoundIcon(Icons.north_east_rounded, size: 36)
          ]
        ])),
        const SizedBox(width: 10),
        Flexible(flex: 3, child: Center(child: SubjectArt(
            photo == 'swap' ? 'Skill Swap' : 'Library', size: 120, clear: true)))
      ]));
}

/// Subject covers are drawn at the device's resolution, including on web.
class SubjectArt extends StatelessWidget {
  final String title;
  final double size;
  final bool clear;
  final int variant;
  const SubjectArt(this.title, {super.key, this.size = 72, this.clear = false, this.variant = 1});

  static const designs = <String, (IconData, int)>{
    'aict lab': (Icons.computer_rounded, 0),
    'applied physics': (Icons.science_outlined, 1),
    'fehm-ul-quran 1': (Icons.auto_stories_outlined, 2),
    'functional english': (Icons.translate_rounded, 3),
    'pakistan studies': (Icons.flag_outlined, 4),
    'information security': (Icons.shield_outlined, 5),
    'mobile computing': (Icons.phone_android_rounded, 6),
    'probability and statistics': (Icons.stacked_line_chart_rounded, 7),
    'civics and community engagement': (Icons.account_balance_outlined, 8),
    'visual programming lab': (Icons.code_rounded, 9),
    'data structures': (Icons.account_tree_outlined, 10),
    'database systems': (Icons.storage_rounded, 11),
    'computer networks': (Icons.hub_outlined, 12),
    'library': (Icons.auto_stories_outlined, 13),
    'skill swap': (Icons.swap_horiz_rounded, 14),
    'next session': (Icons.calendar_month_outlined, 15),
  };
  static const palette = [C.gold, Color(0xFFABBFEA), C.green, Color(0xFFF0AB87),
    Color(0xFF8DCBB9), Color(0xFFC3B6E7), Color(0xFF91CBE3),
    Color(0xFFECA5AE), Color(0xFFEEC788), Color(0xFFB7D991)];
  @override
  Widget build(BuildContext context) {
    final key = title.trim().toLowerCase();
    final design = designs[key] ?? designs.entries.where((entry) => key.startsWith('${entry.key} ')).firstOrNull?.value;
    final seed = (design?.$2 ?? key.codeUnits.fold<int>(0, (n, v) => (n * 31 + v) % 997)) + (variant - 1) * 7;
    final initials = key.split(RegExp(r'\s+')).where((word) => word.isNotEmpty)
        .take(2).map((word) => word[0]).join().toUpperCase();
    return ConstrainedBox(constraints: BoxConstraints(maxWidth: size, maxHeight: size),
      child: AspectRatio(aspectRatio: 1, child: DecoratedBox(
        decoration: BoxDecoration(color: clear ? Colors.transparent : palette[seed % palette.length],
          borderRadius: BorderRadius.circular(size * .24)),
        child: CustomPaint(painter: _CoverLines(seed), child: Center(
          child: design == null
            ? Text(initials, style: TextStyle(color: C.bg, fontWeight: FontWeight.w800, fontSize: size * .28))
            : Icon(design.$1, color: C.bg, size: size * .44)
        )))));
  }
}

class _CoverLines extends CustomPainter {
  final int seed;
  const _CoverLines(this.seed);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);
    final pen = Paint()..color = C.bg..style = PaintingStyle.stroke
      ..strokeWidth = 1.55..strokeCap = StrokeCap.round;
    canvas.translate(50, 50);
    canvas.rotate((seed.isEven ? 1 : -1) * .14);
    if (seed % 3 == 0) {
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-32,-29,32,29),
          const Radius.circular(9)), pen);
      for (int k = -1; k <= 1; k++) {
        canvas.drawLine(Offset(k*9.0,32), Offset(k*9.0,39),pen);
        canvas.drawLine(Offset(k*9.0,-32), Offset(k*9.0,-39),pen);
      }
    } else if (seed % 3 == 1) {
      canvas.drawOval(const Rect.fromLTRB(-36,-28,36,28), pen);
      canvas.drawArc(const Rect.fromLTRB(-31,-34,31,34), .5, 2.1, false, pen);
      canvas.drawArc(const Rect.fromLTRB(-31,-34,31,34), 3.65, 2.1, false, pen);
    } else {
      canvas.drawCircle(Offset.zero, 30, pen);
      for (int k=0; k<16; k++) {
        canvas.rotate(.392699);
        canvas.drawLine(const Offset(0,34), Offset(0,k.isEven ? 40.0 : 37.0),pen);
      }
    }
    for (final p in [const Offset(-33,-33), const Offset(33,33)]) {
      canvas.drawLine(p - const Offset(4,0),p + const Offset(4,0),pen);
      canvas.drawLine(p - const Offset(0,4),p + const Offset(0,4),pen);
    }
    canvas.restore();
  }
  @override
  bool shouldRepaint(_CoverLines oldDelegate) => oldDelegate.seed != seed;
}
