import 'package:flutter/material.dart';
import 'app_state.dart';
import 'data.dart';
import 'motion.dart';
import 'session.dart';
import 'theme.dart';

/// Central navigation helper - every button uses named routes through
/// Flutter's [Navigator] (see `onGenerateRoute` in main.dart).
void go(BuildContext context, String path) =>
    Navigator.pushNamed(context, path);

/// ---------------------------------------------------------------------------
/// Shell = Scaffold
/// ---------------------------------------------------------------------------
/// Every screen is wrapped in this Shell. It is the single place where the
/// Flutter [Scaffold] is used: AppBar, Drawer (mobile navigation), a floating
/// cart button with a pulsing halo, and a scroll-progress bar.
class Shell extends StatefulWidget {
  final List<Widget> children;
  final bool appBar;
  const Shell({super.key, required this.children, this.appBar = true});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final ScrollController _scroll = ScrollController();
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    final max = _scroll.position.maxScrollExtent;
    final v = max <= 0 ? 0.0 : (_scroll.offset / max).clamp(0.0, 1.0);
    if ((v - _progress).abs() > 0.001) setState(() => _progress = v);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context)?.settings.name ?? '/';
    final wide = MediaQuery.of(context).size.width >= 1000;

    return Scaffold(
      // ---- Scaffold.floatingActionButton: the cart ----
      floatingActionButton: route == '/cart'
          ? null
          : ListenableBuilder(
              listenable: app,
              builder: (context, _) {
                final n = app.cartCount;
                return FloatingActionButton.extended(
                  onPressed: () => go(context, '/cart'),
                  backgroundColor: Brand.green,
                  foregroundColor: Colors.white,
                  icon: Badge(
                    isLabelVisible: n > 0,
                    backgroundColor: Brand.clay,
                    label: Text('$n'),
                    child: const Icon(Icons.shopping_cart_outlined),
                  ),
                  label: Text(n > 0 ? 'Cart ($n)' : 'Cart'),
                );
              },
            ),
      appBar: widget.appBar ? _buildAppBar(context, route, wide) : null,
      drawer: widget.appBar && !wide ? _buildDrawer(context, route) : null,
      body: Stack(children: [
        SingleChildScrollView(
          controller: _scroll,
          child: Column(children: [...widget.children, const Footer()]),
        ),
        if (widget.appBar)
          Positioned(top: 0, left: 0, right: 0, child: _ScrollProgress(_progress)),
      ]),
    );
  }

  PreferredSizeWidget _buildAppBar(
      BuildContext context, String route, bool wide) {
    return AppBar(
      toolbarHeight: 74,
      titleSpacing: 24,
      title: InkWell(
        onTap: () => go(context, '/'),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const _LogoBadge(),
          const SizedBox(width: 12),
          Flexible(
            child: Text('MT Alchemy',
                overflow: TextOverflow.ellipsis,
                style: heading(22, color: Brand.green)),
          ),
        ]),
      ),
      actions: [
        if (wide)
          for (final item in topNav)
            _NavLink(
              item: item,
              active: route == item.path,
              onTap: () => go(context, item.path),
            ),
        const _AccountMenu(),
        const SizedBox(width: 16),
      ],
    );
  }

  Widget _buildDrawer(BuildContext context, String route) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Brand.forestDark, Brand.green],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: AnimatedBackdrop(
                intensity: 0.7,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('MT Alchemy',
                        style: heading(24, color: Brand.clay)),
                    const SizedBox(height: 4),
                    Text('People development consultancy',
                        style: body(13, color: Colors.white70)),
                  ],
                ),
              ),
            ),
            for (var i = 0; i < allRoutes.length; i++)
              Reveal(
                delay: Duration(milliseconds: i * 26),
                offset: const Offset(26, 0),
                child: ListTile(
                  leading: Icon(allRoutes[i].icon,
                      color: route == allRoutes[i].path
                          ? Brand.green
                          : Brand.grey),
                  title: Text(allRoutes[i].label,
                      style: TextStyle(
                          fontWeight: route == allRoutes[i].path
                              ? FontWeight.w700
                              : FontWeight.w500)),
                  selected: route == allRoutes[i].path,
                  selectedTileColor: Brand.sageTint,
                  onTap: () {
                    Navigator.pop(context); // close drawer
                    go(context, allRoutes[i].path);
                  },
                ),
              ),
            const Divider(),
            ListTile(
              leading:
                  const Icon(Icons.shopping_cart_outlined, color: Brand.clayDeep),
              title: const Text('Cart'),
              onTap: () {
                Navigator.pop(context);
                go(context, '/cart');
              },
            ),
            ValueListenableBuilder<AppUser?>(
              valueListenable: session,
              builder: (context, user, _) {
                if (user == null) {
                  return ListTile(
                    leading: const Icon(Icons.login, color: Brand.green),
                    title: const Text('Login / Register'),
                    onTap: () {
                      Navigator.pop(context);
                      go(context, '/login');
                    },
                  );
                }
                final isLearner = user.role == UserRole.individual ||
                    user.role == UserRole.guest;
                final links = <NavItem>[
                  NavItem(user.role.home, 'Dashboard',
                      Icons.dashboard_outlined),
                  if (isLearner) ...[
                    const NavItem('/mylearning', 'My Learning',
                        Icons.school_outlined),
                    const NavItem('/certificates', 'Certificates',
                        Icons.workspace_premium_outlined),
                    const NavItem('/myorders', 'My Orders',
                        Icons.receipt_long_outlined),
                  ],
                  const NavItem('/profile', 'Profile', Icons.person_outline),
                ];
                return Column(children: [
                  const Divider(),
                  for (final l in links)
                    ListTile(
                      leading: Icon(l.icon, color: Brand.grey),
                      title: Text(l.label),
                      onTap: () {
                        Navigator.pop(context);
                        go(context, l.path);
                      },
                    ),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Brand.clayDeep),
                    title: const Text('Sign out'),
                    onTap: () {
                      Navigator.pop(context);
                      signOut();
                      Navigator.pushNamedAndRemoveUntil(
                          context, '/', (r) => false);
                    },
                  ),
                ]);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// The "MT" mark.
class _LogoBadge extends StatelessWidget {
  const _LogoBadge();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Brand.clay, Brand.clayDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      alignment: Alignment.center,
      child:
          Text('MT', style: heading(16, color: Brand.ink, weight: FontWeight.w700)),
    );
  }
}

/// AppBar account control: a plain login button for guests, or a dropdown with
/// the signed-in user's name and shortcuts into their portal.
class _AccountMenu extends StatelessWidget {
  const _AccountMenu();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppUser?>(
      valueListenable: session,
      builder: (context, user, _) {
        if (user == null) {
          return TextButton.icon(
            onPressed: () => go(context, '/login'),
            icon: const Icon(Icons.person_outline, size: 20),
            label: const Text('Login'),
          );
        }
        final isLearner = user.role == UserRole.individual ||
            user.role == UserRole.guest;
        return PopupMenuButton<String>(
          tooltip: 'Account',
          onSelected: (value) {
            if (value == 'logout') {
              signOut();
              Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
            } else {
              go(context, value);
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem<String>(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.name,
                      style: body(14, weight: FontWeight.w700)),
                  Text(user.role.label, style: body(12, color: Brand.grey)),
                ],
              ),
            ),
            const PopupMenuDivider(),
            PopupMenuItem<String>(
                value: user.role.home,
                child: const _MenuRow(Icons.dashboard_outlined, 'Dashboard')),
            if (isLearner) ...[
              const PopupMenuItem<String>(
                  value: '/mylearning',
                  child: _MenuRow(Icons.school_outlined, 'My Learning')),
              const PopupMenuItem<String>(
                  value: '/certificates',
                  child:
                      _MenuRow(Icons.workspace_premium_outlined, 'Certificates')),
              const PopupMenuItem<String>(
                  value: '/myorders',
                  child: _MenuRow(Icons.receipt_long_outlined, 'My Orders')),
            ],
            const PopupMenuItem<String>(
                value: '/profile',
                child: _MenuRow(Icons.person_outline, 'Profile')),
            const PopupMenuDivider(),
            const PopupMenuItem<String>(
                value: 'logout', child: _MenuRow(Icons.logout, 'Sign out')),
          ],
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
            decoration: BoxDecoration(
              color: Brand.sageTint,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Brand.line),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: Brand.green,
                child: Text(user.initials,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 8),
              Text(user.firstName,
                  style: body(13.5, weight: FontWeight.w600)),
              const Icon(Icons.expand_more, size: 18, color: Brand.grey),
            ]),
          ),
        );
      },
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MenuRow(this.icon, this.label);
  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, size: 18, color: Brand.sage),
        const SizedBox(width: 10),
        Text(label),
      ]);
}

/// AppBar link with a sliding active/hover underline.
class _NavLink extends StatefulWidget {
  final NavItem item;
  final bool active;
  final VoidCallback onTap;
  const _NavLink({required this.item, required this.active, required this.onTap});

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    final on = widget.active || _hover;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: TextButton(
        onPressed: widget.onTap,
        style: TextButton.styleFrom(
          foregroundColor: on ? Brand.green : Brand.ink,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
            widget.item.label,
            style: TextStyle(
              color: on ? Brand.green : Brand.ink,
              fontWeight: on ? FontWeight.w700 : FontWeight.w500,
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            height: 2,
            width: on ? 20 : 0,
            decoration: BoxDecoration(
              color: Brand.clay,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Thin accent bar that tracks reading progress down the page.
class _ScrollProgress extends StatelessWidget {
  final double value;
  const _ScrollProgress(this.value);
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 2,
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(color: Brand.clay),
          ),
        ),
      );
}

/// ---------------------------------------------------------------------------
/// Section = Container
/// ---------------------------------------------------------------------------
/// Reusable page band. Demonstrates [Container] used for width, padding,
/// background colour / gradient and max-width centring. Content reveals itself
/// as it scrolls into view, and an optional [backdrop] paints full-bleed
/// animation behind it.
class Section extends StatelessWidget {
  final Widget child;
  final Color? color;
  final Gradient? gradient;
  final double vertical;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;
  final Widget? backdrop;
  final bool reveal;
  final Duration revealDelay;
  const Section({
    super.key,
    required this.child,
    this.color,
    this.gradient,
    this.vertical = 84,
    this.maxWidth = 1180,
    this.padding,
    this.backdrop,
    this.reveal = true,
    this.revealDelay = Duration.zero,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = padding ??
        EdgeInsets.symmetric(vertical: vertical, horizontal: 20);
    Widget content = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
    if (reveal) {
      content = Reveal(
        trigger: RevealTrigger.scroll,
        delay: revealDelay,
        child: content,
      );
    }
    content = Padding(padding: resolved, child: content);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(color: color, gradient: gradient),
      child: backdrop == null
          ? content
          : Stack(children: [
              Positioned.fill(child: backdrop!),
              content,
            ]),
    );
  }
}

/// A Container used specifically as a decorated card - grouped content,
/// rounded border, soft shadow. Used across the whole app.
class Panel extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;
  const Panel({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(24),
    this.borderColor,
    this.radius = 14,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? Brand.line),
        boxShadow: const [
          BoxShadow(
              color: Color(0x142A2A24), blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      padding: padding,
      // Material provides the ink/background surface required by ListTile and
      // its variants (RadioListTile, CheckboxListTile) when placed on a
      // coloured Container.
      child: Material(
        type: MaterialType.transparency,
        child: onTap == null
            ? child
            : InkWell(
                borderRadius: BorderRadius.circular(radius),
                onTap: onTap,
                child: child,
              ),
      ),
    );
  }
}

/// Small uppercase label used above headings.
class Eyebrow extends StatelessWidget {
  final String text;
  final Color color;
  const Eyebrow(this.text, {super.key, this.color = Brand.green});
  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: TextStyle(
            color: color,
            letterSpacing: 2.2,
            fontWeight: FontWeight.w700,
            fontSize: 13),
      );
}

/// ---------------------------------------------------------------------------
/// Hero
/// ---------------------------------------------------------------------------
class PageHero extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final List<Widget> actions;
  final String? image;
  const PageHero({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.actions = const [],
    this.image,
  });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 900;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Reveal(
          duration: const Duration(milliseconds: 520),
          child: Eyebrow(eyebrow, color: Brand.clayDeep),
        ),
        const SizedBox(height: 18),
        Reveal(
          delay: const Duration(milliseconds: 110),
          duration: const Duration(milliseconds: 700),
          offset: const Offset(0, 42),
          child: GradientText(title, style: heading(wide ? 46 : 32)),
        ),
        const SizedBox(height: 18),
        Reveal(
          delay: const Duration(milliseconds: 240),
          child: Text(subtitle, style: body(18, color: Brand.grey)),
        ),
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 30),
          Reveal(
            delay: const Duration(milliseconds: 380),
            child: Wrap(spacing: 14, runSpacing: 14, children: actions),
          ),
        ],
      ],
    );

    return Section(
      vertical: 72,
      reveal: false,
      gradient: const LinearGradient(
        colors: [Brand.sageTint, Brand.paper],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      backdrop: const AnimatedBackdrop(
        intensity: 0.5,
        colors: [Brand.sageLight, Brand.clay, Brand.greenLight],
      ),
      child: wide && image != null
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 3, child: text),
                const SizedBox(width: 44),
                Expanded(
                  flex: 2,
                  child: Reveal(
                    delay: const Duration(milliseconds: 220),
                    duration: const Duration(milliseconds: 800),
                    beginScale: 0.97,
                    offset: const Offset(0, 20),
                    child: _HeroImage(image!),
                  ),
                ),
              ],
            )
          : text,
    );
  }
}

class _HeroImage extends StatelessWidget {
  final String image;
  const _HeroImage(this.image);
  @override
  Widget build(BuildContext context) => Container(
        height: 360,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white, width: 6),
          image: DecorationImage(image: AssetImage(image), fit: BoxFit.cover),
          boxShadow: const [
            BoxShadow(
                color: Color(0x2E2A2A22), blurRadius: 38, offset: Offset(0, 18)),
          ],
        ),
      );
}

/// ---------------------------------------------------------------------------
/// Cards & grids
/// ---------------------------------------------------------------------------
class ServiceCard extends StatelessWidget {
  final ServiceItem item;
  final bool showCta;
  const ServiceCard(this.item, {super.key, this.showCta = false});
  @override
  Widget build(BuildContext context) => HoverLift(
        glow: Brand.sage,
        child: Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Brand.sageTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: Brand.green, size: 22),
              ),
              const SizedBox(height: 16),
              Text(item.title, style: heading(19)),
              const SizedBox(height: 8),
              Text(item.blurb, style: body(14.5, color: Brand.grey)),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Brand.mist,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('For: ${item.whoFor}',
                    style: body(12,
                        color: Brand.green, weight: FontWeight.w600)),
              ),
              if (showCta) ...[
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: () => go(context, '/contact'),
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: const Text('Enquire'),
                ),
              ],
            ],
          ),
        ),
      );
}

class CourseCard extends StatelessWidget {
  final Course course;
  const CourseCard(this.course, {super.key});
  @override
  Widget build(BuildContext context) => HoverLift(
        glow: Brand.sage,
        child: Panel(
          onTap: () =>
              Navigator.pushNamed(context, '/course', arguments: course),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(14)),
                child: HoverZoom(
                  child: Image.asset(course.image,
                      height: 150, width: double.infinity, fit: BoxFit.cover),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.category.toUpperCase(),
                        style: body(11.5,
                                color: Brand.clayDeep, weight: FontWeight.w700)
                            .copyWith(letterSpacing: 1.2)),
                    const SizedBox(height: 6),
                    Text(course.title, style: heading(18), maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 10),
                    Row(children: [
                      const Icon(Icons.person_outline,
                          size: 15, color: Brand.grey),
                      const SizedBox(width: 4),
                      Expanded(
                          child: Text(course.instructor,
                              style: body(12.5, color: Brand.grey),
                              overflow: TextOverflow.ellipsis)),
                    ]),
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.access_time, size: 15, color: Brand.grey),
                      const SizedBox(width: 4),
                      Text('${course.duration} · ${course.modules} modules',
                          style: body(12.5, color: Brand.grey)),
                    ]),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('RM${course.price.toStringAsFixed(0)}',
                            style: heading(18, color: Brand.green)),
                        Row(children: [
                          const Icon(Icons.star,
                              size: 16, color: Brand.clayDeep),
                          const SizedBox(width: 4),
                          Text(course.rating.toStringAsFixed(1), style: body(13)),
                        ]),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class ProductCard extends StatelessWidget {
  final Product product;
  const ProductCard(this.product, {super.key});
  @override
  Widget build(BuildContext context) => HoverLift(
        glow: Brand.greenLight,
        child: Panel(
          onTap: () =>
              Navigator.pushNamed(context, '/product', arguments: product),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(14)),
                  child: HoverZoom(
                    child: Image.asset(product.image,
                        height: 160, width: double.infinity, fit: BoxFit.cover),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: product.type == 'Digital'
                          ? Brand.sageLight
                          : Brand.green,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(product.type,
                        style: body(11,
                            color: product.type == 'Digital'
                                ? Brand.forestDark
                                : Colors.white,
                            weight: FontWeight.w700)),
                  ),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.category,
                        style: body(12,
                            color: Brand.grey, weight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(product.name, style: heading(17), maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 8),
                    Text(product.description,
                        style: body(13, color: Brand.grey),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 14),
                    Text('RM${product.price.toStringAsFixed(0)}',
                        style: heading(18, color: Brand.green)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class StoryCard extends StatelessWidget {
  final ImpactStory story;
  const StoryCard(this.story, {super.key});
  @override
  Widget build(BuildContext context) => HoverLift(
        glow: Brand.clayDeep,
        child: Panel(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(14)),
                child: HoverZoom(
                  child: Image.asset(story.image,
                      height: 170, width: double.infinity, fit: BoxFit.cover),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                            color: Brand.clay,
                            borderRadius: BorderRadius.circular(6)),
                        child: Text(story.clientType,
                            style: body(11,
                                color: Brand.forestDark,
                                weight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(story.participants,
                              overflow: TextOverflow.ellipsis,
                              style: body(12, color: Brand.grey))),
                    ]),
                    const SizedBox(height: 12),
                    Text(story.title, style: heading(18)),
                    const SizedBox(height: 8),
                    Text(story.outcome, style: body(13.5, color: Brand.grey)),
                    const SizedBox(height: 12),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final t in story.tags)
                        Chip(
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          backgroundColor: Brand.mist,
                          side: BorderSide.none,
                          label: Text(t, style: body(11.5)),
                        ),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

/// Responsive wrap grid used by every content page. Children cascade in with a
/// small stagger so grids feel alive as they enter the viewport.
class CardGrid extends StatelessWidget {
  final List<Widget> children;
  final double minWidth;
  const CardGrid({super.key, required this.children, this.minWidth = 300});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final cols = (box.maxWidth / minWidth).floor().clamp(1, 3);
        final w = (box.maxWidth - (cols - 1) * 20) / cols;
        return Wrap(
          spacing: 20,
          runSpacing: 20,
          children: [
            for (var i = 0; i < children.length; i++)
              SizedBox(
                width: w,
                child: Reveal(
                  trigger: RevealTrigger.scroll,
                  delay: Duration(milliseconds: i.clamp(0, 5) * 85),
                  child: children[i],
                ),
              ),
          ],
        );
      });
}

/// A container-based heading block used at the top of content sections.
class SectionHeading extends StatelessWidget {
  final String title;
  final String? intro;
  final bool center;
  const SectionHeading(this.title, {super.key, this.intro, this.center = false});
  @override
  Widget build(BuildContext context) => Reveal(
        trigger: RevealTrigger.scroll,
        child: Column(
          crossAxisAlignment:
              center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            Align(
              alignment:
                  center ? Alignment.center : Alignment.centerLeft,
              child: const DrawBar(),
            ),
            const SizedBox(height: 14),
            Text(title,
                textAlign: center ? TextAlign.center : TextAlign.start,
                style: heading(30)),
            if (intro != null) ...[
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Text(intro!,
                    textAlign: center ? TextAlign.center : TextAlign.start,
                    style: body(16, color: Brand.grey)),
              ),
            ],
          ],
        ),
      );
}

class CtaBand extends StatelessWidget {
  final String title;
  final String label;
  final String path;
  const CtaBand({
    super.key,
    this.title = "Let's build a thriving workplace together.",
    this.label = 'Get a Free Consultation',
    this.path = '/contact',
  });
  @override
  Widget build(BuildContext context) => Section(
        reveal: false,
        gradient: const LinearGradient(
          colors: [Brand.forestDark, Brand.green],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        backdrop: const AnimatedBackdrop(
          intensity: 0.55,
          colors: [Brand.sageLight, Brand.clay],
        ),
        child: Column(children: [
          Reveal(
            trigger: RevealTrigger.scroll,
            child: Text(title,
                textAlign: TextAlign.center,
                style: heading(30, color: Brand.sageLight)),
          ),
          const SizedBox(height: 22),
          Reveal(
            trigger: RevealTrigger.scroll,
            delay: const Duration(milliseconds: 140),
            child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: Brand.clay,
                    foregroundColor: Colors.white),
                onPressed: () => go(context, path),
                child: Text(label)),
          ),
        ]),
      );
}

class StatTile extends StatelessWidget {
  final String value;
  final String label;
  const StatTile(this.value, this.label, {super.key});
  @override
  Widget build(BuildContext context) => HoverLift(
        glow: Brand.clay,
        cursorClick: false,
        child: Panel(
          color: Colors.white.withValues(alpha: 0.06),
          borderColor: Colors.white24,
          child: Column(children: [
            AnimatedCount(value, style: heading(34, color: Brand.clay)),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: body(14, color: Colors.white70)),
          ]),
        ),
      );
}

/// A transformation pathway: Discover - Design - Deliver - Sustain. On wide
/// screens the steps sit on an animated gradient rail.
class JourneyStrip extends StatelessWidget {
  final List<(String, String, IconData)> steps;
  const JourneyStrip({
    super.key,
    this.steps = const [
      ('Discover', 'Listen to your people, culture and goals.', Icons.search),
      ('Design', 'Shape a human-centred programme around them.',
          Icons.architecture),
      ('Deliver', 'Facilitate with energy, evidence and care.',
          Icons.handshake_outlined),
      ('Sustain', 'Embed habits that keep the change alive.',
          Icons.trending_up),
    ],
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 820;
        final items = [
          for (var i = 0; i < steps.length; i++)
            Reveal(
              trigger: RevealTrigger.scroll,
              delay: Duration(milliseconds: i * 110),
              child: _JourneyStep(index: i + 1, step: steps[i]),
            ),
        ];
        if (!wide) {
          return Column(children: [
            for (var i = 0; i < items.length; i++) ...[
              items[i],
              if (i != items.length - 1) const SizedBox(height: 16),
            ],
          ]);
        }
        return Stack(children: [
          Positioned(
            top: 45,
            left: 24,
            right: 24,
            child: Container(
              height: 2,
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [
                  Brand.green,
                  Brand.clay,
                  Brand.sage,
                ]),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final item in items)
                Expanded(
                    child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: item)),
            ],
          ),
        ]);
      });
}

class _JourneyStep extends StatelessWidget {
  final int index;
  final (String, String, IconData) step;
  const _JourneyStep({required this.index, required this.step});
  @override
  Widget build(BuildContext context) => HoverLift(
        glow: Brand.sage,
        cursorClick: false,
        child: Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      colors: [Brand.green, Brand.greenLight],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(step.$3, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Text('0$index',
                  style: heading(26, color: Brand.clayDeep)),
            ]),
            const SizedBox(height: 14),
            Text(step.$1, style: heading(18)),
            const SizedBox(height: 6),
            Text(step.$2, style: body(13.5, color: Brand.grey)),
          ]),
        ),
      );
}

class Footer extends StatelessWidget {
  const Footer({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: Brand.forestDark,
        child: Column(children: [
          Container(
            height: 3,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                  colors: [Brand.green, Brand.clay, Brand.sage]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Reveal(
                  trigger: RevealTrigger.scroll,
                  child: Column(children: [
                    Text('MT Alchemy',
                        style: heading(26, color: Brand.clay)),
                    const SizedBox(height: 8),
                    Text(
                        'Elevate your value: master human intelligence in a rapidly evolving AI-driven world.',
                        textAlign: TextAlign.center,
                        style: body(14, color: Colors.white70)),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final r in allRoutes)
                          TextButton(
                            onPressed: () => go(context, r.path),
                            child: Text(r.label,
                                style: body(13.5, color: Colors.white)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('© 2026 MT Alchemy | Kaedae Event Management',
                        style: body(12, color: Colors.white38)),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      );
}