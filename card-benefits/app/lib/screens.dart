import 'dart:ui' show DisplayFeatureType;

import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'card_tile.dart';
import 'celebrate.dart';
import 'models.dart';
import 'nav_dock.dart';
import 'nearby.dart';
import 'nearby_view.dart';
import 'purchase.dart';
import 'store.dart';
import 'suggest.dart';
import 'theme.dart';
import 'wordmark.dart';

/// At this width there is room for a list and a detail side by side.
const wideWidth = 600.0;

String money(double v) =>
    '\$${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2)}';

String daysText(int d) =>
    d == 0 ? 'Ends today' : '$d ${d == 1 ? 'day' : 'days'} left';

const List<NavItem> _destinations = [
  (icon: Icons.timer_outlined, active: Icons.timer, label: 'To use'),
  (icon: Icons.near_me_outlined, active: Icons.near_me, label: 'Nearby'),
  (icon: Icons.style_outlined, active: Icons.style, label: 'Cards'),
  (
    icon: Icons.star_outline_rounded,
    active: Icons.star_rounded,
    label: 'Best card',
  ),
];

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.store,
    required this.purchases,
    required this.catalog,
  });
  final Store store;
  final Purchases purchases;
  final List<CreditCard> catalog;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int tab = 0;
  String? selected; // "cardId/benefitId"

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Dates may have moved on while the app was in the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  Store get store => widget.store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final wide = MediaQuery.sizeOf(context).width >= wideWidth;
      final body = switch (tab) {
        0 => _toUse(wide),
        1 => NearbyView(
          cards: store.cards,
          now: store.now(),
          source: const SamplePlaces(),
        ),
        2 => _cards(),
        _ => _best(),
      };
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              if (wide)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Center(child: _dock(vertical: true)),
                ),
              Expanded(child: body),
            ],
          ),
        ),
        bottomNavigationBar: wide
            ? null
            : SafeArea(
                minimum: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: _dock(),
                ),
              ),
      );
    },
  );

  Widget _dock({bool vertical = false}) => NavDock(
    items: _destinations,
    index: tab,
    vertical: vertical,
    onSelected: (i) => setState(() => tab = i),
  );

  Widget _page(List<Widget> children) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      for (final c in children)
        Padding(padding: const EdgeInsets.only(bottom: 12), child: c),
    ],
  );

  Widget _title(String t) => Text(
    t,
    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
  );

  // ---- To use -------------------------------------------------------------

  Widget _toUse(bool wide) {
    final dues = dueList(store.cards, store.now());
    final open = dues.where((d) => d.left > 0).toList();
    final total = open.fold<double>(0, (s, d) => s + d.left);
    String id(Due d) => '${d.card.id}/${d.benefit.id}';
    final current =
        dues.where((d) => id(d) == selected).firstOrNull ?? dues.firstOrNull;

    final list = _page([
      Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              AppIconChoice.classic.asset,
              width: 32,
              height: 32,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(child: Wordmark(size: 24)),
          IconButton(
            tooltip: 'Appearance',
            icon: const Icon(Icons.palette_outlined),
            onPressed: _themes,
          ),
        ],
      ),
      _title('Use it or lose it'),
      if (store.cards.isEmpty)
        FilledButton(
          onPressed: () => setState(() => tab = 2),
          child: const Text('Add your first card'),
        )
      else
        _hero(total, open),
      if (store.unlocked && store.challenge.$2 > 0) _challenge(),
      for (final d in dues)
        _DueTile(
          due: d,
          selected: wide && current != null && id(d) == id(current),
          onTap: () {
            setState(() => selected = id(d));
            if (!wide) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(),
                    body: ListenableBuilder(
                      listenable: store,
                      builder: (context, _) =>
                          _Detail(store, d.card, d.benefit),
                    ),
                  ),
                ),
              );
            }
          },
        ),
    ]);
    if (!wide || current == null) return list;

    return LayoutBuilder(
      builder: (context, box) {
        // On a book-style foldable, keep both panes clear of a vertical hinge.
        final media = MediaQuery.of(context);
        final hinge = media.displayFeatures
            .where(
              (f) =>
                  (f.type == DisplayFeatureType.hinge ||
                      f.type == DisplayFeatureType.fold) &&
                  f.bounds.height > f.bounds.width,
            )
            .firstOrNull;
        final paneLeft = media.size.width - box.maxWidth;
        var listWidth = (box.maxWidth * 0.45).clamp(260.0, 420.0);
        var gap = 1.0;
        if (hinge != null && hinge.bounds.left - paneLeft >= 240) {
          listWidth = hinge.bounds.left - paneLeft;
          gap = hinge.bounds.width < 1 ? 1 : hinge.bounds.width;
        }
        return Row(
          children: [
            SizedBox(width: listWidth, child: list),
            SizedBox(
              width: gap,
              child: ColoredBox(color: Palette.of(context).border),
            ),
            Expanded(
              child: ColoredBox(
                color: Theme.of(context).cardTheme.color!,
                child: _Detail(store, current.card, current.benefit),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Theme and home screen icon. The extras come with the unlock.
  Future<void> _themes() async {
    final icon = await AppIcons.current();
    if (!mounted) return;
    Widget? mark(bool current, bool locked) => current
        ? const Icon(Icons.check)
        : locked
        ? const Icon(Icons.lock_outline, semanticLabel: 'Locked')
        : null;
    Widget heading(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
    final picked = await showModalBottomSheet<Enum>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            heading('Theme'),
            for (final t in AppTheme.values)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: t.panel,
                  child: CircleAvatar(radius: 8, backgroundColor: t.accent),
                ),
                title: Text(t.label),
                trailing: mark(
                  t == store.theme,
                  !store.unlocked && t != AppTheme.free,
                ),
                onTap: () => Navigator.pop(context, t),
              ),
            if (AppIcons.supported) ...[
              heading('App icon'),
              for (final i in AppIconChoice.values)
                ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(i.asset, width: 40, height: 40),
                  ),
                  title: Text(i.label),
                  trailing: mark(
                    i == icon,
                    !store.unlocked && i != AppIconChoice.classic,
                  ),
                  onTap: () => Navigator.pop(context, i),
                ),
            ],
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (picked is AppTheme) {
      if (!store.setTheme(picked)) _paywall();
    } else if (picked is AppIconChoice) {
      if (!store.unlocked && picked != AppIconChoice.classic) {
        _paywall();
      } else if (!await AppIcons.set(picked) && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not change the icon.')),
        );
      }
    }
  }

  Widget _hero(double total, List<Due> open) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Palette.of(context).panel,
      border: Border.all(color: Palette.of(context).border),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Still unused', style: TextStyle(color: Colors.white70)),
        Text(
          money(total),
          style: TextStyle(
            color: Palette.of(context).accent,
            fontSize: 44,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          open.isEmpty
              ? 'Everything is used for now.'
              : 'Next: ${open.first.benefit.name}, ${daysText(open.first.daysLeft).toLowerCase()}.',
          style: const TextStyle(color: Colors.white),
        ),
      ],
    ),
  );

  Widget _challenge() {
    final (done, all) = store.challenge;
    final streak = store.streak;
    final month = const [
      'January', 'February', 'March', 'April', 'May', 'June', 'July', //
      'August', 'September', 'October', 'November', 'December',
    ][store.now().month - 1];
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$month challenge',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (streak > 0) Text('🔥 $streak-month streak'),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: done / all, minHeight: 6),
            const SizedBox(height: 8),
            Text(
              done == all
                  ? 'Clean sweep! Every monthly credit used.'
                  : '$done of $all monthly credits used',
            ),
          ],
        ),
      ),
    );
  }

  // ---- Cards --------------------------------------------------------------

  Widget _cards() => _page([
    _title('My cards'),
    for (final c in store.cards)
      Card(
        margin: EdgeInsets.zero,
        child: ExpansionTile(
          shape: const Border(),
          leading: CardTile(color: c.color),
          title: Text(c.name),
          subtitle: Text(
            'Fee ${money(c.fee)} · ${money(c.usedThisYear(store.now()))} used this year',
          ),
          children: [
            CardTile(color: c.color, name: c.name, width: 260),
            Padding(
              padding: const EdgeInsets.all(8),
              child: ColorChoice(
                value: c.color,
                onChanged: (v) => store.setColor(c, v),
              ),
            ),
            for (final b in c.benefits)
              ListTile(
                title: Text(b.name),
                subtitle: Text('${money(b.amount)} · ${b.period.label}'),
              ),
            OverflowBar(
              children: [
                TextButton(
                  onPressed: () => _addBenefit(c),
                  child: const Text('Add a benefit'),
                ),
                if (c.benefits.any((b) => b.cardYear))
                  TextButton(
                    onPressed: () async {
                      final date = await _askOpened(c);
                      if (date != null) store.setOpened(c, date);
                    },
                    child: const Text('Opening date'),
                  ),
                TextButton(
                  onPressed: () => editRates(context, store, c),
                  child: const Text('Reward rates'),
                ),
                TextButton(
                  onPressed: () => _confirmRemove(c),
                  child: const Text('Remove card'),
                ),
              ],
            ),
          ],
        ),
      ),
    FilledButton(onPressed: _addCard, child: const Text('Add a card')),
    if (!store.unlocked)
      OutlinedButton(
        onPressed: _paywall,
        child: const Text('Unlock all cards, one payment'),
      ),
  ]);

  Future<void> _addCard() async {
    if (!store.canAddCard) return _paywall();
    final picked = await showModalBottomSheet<CreditCard>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('My card is not listed'),
              onTap: () =>
                  Navigator.pop(context, CreditCard(id: '', name: '', fee: 0)),
            ),
            for (final c in widget.catalog)
              ListTile(
                leading: CardTile(color: c.color),
                title: Text(c.name),
                subtitle: Text(
                  'Fee ${money(c.fee)} · ${c.benefits.length} '
                  '${c.benefits.length == 1 ? 'credit' : 'credits'} tracked',
                ),
                enabled: !store.cards.any((x) => x.id == c.id),
                onTap: () => Navigator.pop(context, c),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    if (picked.id.isEmpty) {
      final v = await _ask('Your card', ['Card name', 'Annual fee'], {1});
      if (v == null) return;
      _added(CreditCard(id: _newId(), name: v[0], fee: double.parse(v[1])));
    } else {
      // Copy, so usage is never written into the catalog.
      final card = CreditCard.fromJson(picked.toJson());
      if (card.benefits.any((b) => b.cardYear)) {
        card.opened = await _askOpened(card);
      }
      _added(card);
    }
  }

  /// Some credits reset each year the card was opened. Skipping is allowed.
  Future<DateTime?> _askOpened(CreditCard c) async {
    final today = store.now();
    return showDatePicker(
      context: context,
      helpText: 'When did you open ${c.name}?',
      cancelText: 'Skip',
      initialDate: c.opened ?? today,
      firstDate: DateTime(1990),
      lastDate: today,
    );
  }

  /// Saves a new card and, for paid users, welcomes it.
  void _added(CreditCard c) {
    if (!mounted || !store.addCard(c) || !store.unlocked) return;
    final yearly = c.benefits.fold<double>(
      0,
      (sum, b) => sum + b.amount * 12 / b.period.months,
    );
    celebrate(
      Overlay.of(context, rootOverlay: true),
      'Card added!',
      yearly > 0 ? '${money(yearly)} a year in credits to collect.' : c.name,
    );
  }

  Future<void> _addBenefit(CreditCard c) async {
    var period = Period.monthly;
    String? category;
    final v = await _ask(
      'New benefit',
      ['Name', 'Amount'],
      {1},
      extra: StatefulBuilder(
        builder: (context, set) => Column(
          children: [
            DropdownButton<Period>(
              isExpanded: true,
              value: period,
              items: [
                for (final p in Period.values)
                  DropdownMenuItem(value: p, child: Text(p.label)),
              ],
              onChanged: (p) => set(() => period = p!),
            ),
            DropdownButton<String?>(
              isExpanded: true,
              value: category,
              items: [
                const DropdownMenuItem(child: Text('Not tied to a place type')),
                for (final c in placeCategories)
                  DropdownMenuItem(value: c, child: Text('Used at: $c')),
              ],
              onChanged: (c) => set(() => category = c),
            ),
          ],
        ),
      ),
    );
    if (v == null) return;
    store.addBenefit(
      c,
      Benefit(
        id: _newId(),
        name: v[0],
        amount: double.parse(v[1]),
        period: period,
        category: category,
      ),
    );
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  /// A small form. Returns null if cancelled.
  Future<List<String>?> _ask(
    String title,
    List<String> labels,
    Set<int> numbers, {
    Widget? extra,
  }) {
    final form = GlobalKey<FormState>();
    final values = List.filled(labels.length, '');
    return showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < labels.length; i++)
                TextFormField(
                  decoration: InputDecoration(labelText: labels[i]),
                  keyboardType: numbers.contains(i)
                      ? const TextInputType.numberWithOptions(decimal: true)
                      : null,
                  validator: (s) {
                    final t = (s ?? '').trim();
                    if (t.isEmpty) return 'Required';
                    if (!numbers.contains(i)) return null;
                    final n = double.tryParse(t);
                    return n == null || !n.isFinite || n < 0
                        ? 'Enter a number'
                        : null;
                  },
                  onSaved: (s) => values[i] = s!.trim(),
                ),
              ?extra,
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!form.currentState!.validate()) return;
              form.currentState!.save();
              Navigator.pop(context, values);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRemove(CreditCard c) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${c.name}?'),
        content: const Text('Its usage history is deleted too.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (yes == true) store.removeCard(c);
  }

  void _paywall() => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => Paywall(store, widget.purchases)),
  );

  // ---- Best card ----------------------------------------------------------

  Widget _best() {
    final best = bestByCategory(store.cards);
    return _page([
      _title('Which card to use'),
      FilledButton.icon(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => SuggestScreen(store))),
        icon: const Icon(Icons.auto_awesome_outlined),
        label: const Text('Find a card that earns more'),
      ),
      if (best.isEmpty) const Text('Add a card with reward rates first.'),
      for (final e in best.entries)
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            title: Text(e.key),
            subtitle: Text(e.value.$1.name),
            trailing: Text(
              '${money(e.value.$2).substring(1)}×',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      if (best.isNotEmpty)
        const Text('Compares multipliers only, not what each point is worth.'),
    ]);
  }
}

class _DueTile extends StatelessWidget {
  const _DueTile({
    required this.due,
    required this.selected,
    required this.onTap,
  });
  final Due due;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(
        color: selected
            ? Theme.of(context).colorScheme.primary
            : Palette.of(context).border,
        width: selected ? 2 : 1,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    due.benefit.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  money(due.left),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: due.benefit.amount <= 0
                  ? 0
                  : 1 - due.left / due.benefit.amount,
              semanticsLabel: 'Used',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                CardTile(color: due.card.color, width: 30),
                const SizedBox(width: 8),
                Expanded(child: Text(due.card.name)),
                Text(
                  due.left <= 0 ? 'Used up' : daysText(due.daysLeft),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: due.left > 0 && due.daysLeft <= 14
                        ? Palette.of(context).warn
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Detail extends StatelessWidget {
  const _Detail(this.store, this.card, this.benefit);
  final Store store;
  final CreditCard card;
  final Benefit benefit;

  /// Logs the use and, for paid users, celebrates what it completed.
  void _use(OverlayState overlay, double amount) {
    final win = store.logUse(card, benefit, amount);
    if (win == null || !store.unlocked) return;
    if (win == Win.sweep) {
      celebrate(overlay, 'Clean sweep!', 'Every monthly credit used.');
    } else {
      celebrate(
        overlay,
        'Nailed it!',
        'You used all ${money(benefit.amount)} of ${benefit.name}.',
      );
    }
  }

  Future<void> _log(BuildContext context) async {
    final overlay = Overlay.of(context, rootOverlay: true);
    var text = '';
    final amount = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log a purchase'),
        content: TextField(
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(prefixText: '\$ '),
          onChanged: (s) => text = s,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, double.tryParse(text)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (amount != null && amount.isFinite) {
      _use(overlay, amount);
    }
  }

  @override
  Widget build(BuildContext context) {
    final due = Due(card, benefit, store.now());
    final last = due.window.lastDay;
    return ListView(
      padding: const EdgeInsets.all(28),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: CardTile(color: card.color, name: card.name, width: 220),
        ),
        const SizedBox(height: 16),
        Text('${card.name} · ${benefit.period.label}'),
        const SizedBox(height: 8),
        Text(
          '${money(benefit.amount)} ${benefit.name}',
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          '${money(due.left)} left. Use by ${MaterialLocalizations.of(context).formatMediumDate(DateTime(last.year, last.month, last.day))}.',
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            if (due.left > 0) ...[
              FilledButton(
                onPressed: () => _log(context),
                child: const Text('Log a purchase'),
              ),
              OutlinedButton(
                onPressed: () =>
                    _use(Overlay.of(context, rootOverlay: true), due.left),
                child: const Text('Mark all used'),
              ),
            ],
            if (due.left < benefit.amount)
              TextButton(
                onPressed: () => store.resetUse(card, benefit),
                child: const Text('Reset'),
              ),
          ],
        ),
        if (benefit.ended(store.now()))
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text('This offer has ended.'),
          ),
        if (benefit.note != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(benefit.note!),
          ),
        if (benefit.cardYear && card.opened == null)
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text(
              'This resets with your card year. Add the opening date on the '
              'Cards tab; until then the calendar year is shown.',
            ),
          ),
        if (benefit.where.isNotEmpty) ...[
          const SizedBox(height: 24),
          const Text(
            'Where it works',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          for (final w in benefit.where)
            ListTile(contentPadding: EdgeInsets.zero, title: Text(w)),
        ],
      ],
    );
  }
}

class Paywall extends StatelessWidget {
  const Paywall(this.store, this.purchases, {super.key});
  final Store store;
  final Purchases purchases;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Scaffold(
      backgroundColor: palette.panel,
      appBar: AppBar(
        backgroundColor: palette.panel,
        foregroundColor: Colors.white,
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([store, purchases]),
        builder: (context, _) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Get back what your annual fees pay for',
                  style: TextStyle(
                    color: palette.accent,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 24),
                for (final (title, sub) in const [
                  ('All your cards', 'The free version holds two'),
                  ('Deadline reminders', 'Before every credit expires'),
                  ('Challenges', 'Confetti, monthly goals and streaks'),
                  ('Themes and icons', 'Make Credvo look the way you like'),
                  ('No bank login', 'Your card numbers are never asked for'),
                ])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    textColor: Colors.white,
                    title: Text(title),
                    subtitle: Text(sub),
                  ),
                const SizedBox(height: 24),
                if (store.unlocked)
                  Text(
                    'Unlocked. Thank you!',
                    style: TextStyle(color: palette.accent, fontSize: 20),
                  )
                else ...[
                  Text(
                    '${purchases.product?.price ?? '\$14.99'} once',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Text(
                    'No subscription.',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: const Color(0xFF111111),
                    ),
                    onPressed: purchases.buy,
                    child: const Text('Buy once'),
                  ),
                  TextButton(
                    onPressed: purchases.restore,
                    child: const Text(
                      'Restore purchase',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  if (purchases.error != null)
                    Text(
                      purchases.error!,
                      style: const TextStyle(color: Colors.white),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
