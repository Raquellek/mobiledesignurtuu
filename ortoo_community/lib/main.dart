import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'firebase_community.dart';
import 'platform_files.dart' as platform;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(OrtooApp(initialTheme: await platform.restoreTheme()));
}

enum OrtooTheme {
  forest('Хар ногоон', 0xff12231f, 0xff203e34, 0xff38d6ae),
  graphite('Графит хар', 0xff121212, 0xff242424, 0xffededed),
  cloud('Цагаан + хөх', 0xffffffff, 0xffe8eff8, 0xff1854b5),
  midnight('Бараан хөх + цэнхэр', 0xff101927, 0xff1d2d45, 0xff85b7ff);

  const OrtooTheme(this.label, this.background, this.panel, this.accent);
  final String label;
  final int background, panel, accent;

  ThemeData get data {
    final light = this == cloud;
    final brightness = light ? Brightness.light : Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: Color(accent),
          brightness: brightness,
        ).copyWith(
          primary: Color(accent),
          onPrimary: light ? Colors.white : const Color(0xff102019),
          surface: Color(background),
          surfaceContainerHighest: Color(panel),
          surfaceContainerLow: Color(panel),
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: const AppBarTheme(centerTitle: false),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Color(panel),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class Community {
  Community(
    this.name,
    this.category,
    this.description, {
    this.members = 1,
    this.inviteOnly = false,
    this.joined = false,
  });
  final String name, category, description;
  final int members;
  final bool inviteOnly;
  bool joined;
}

class Attachment {
  const Attachment(this.name, this.bytes, {required this.isImage});
  final String name;
  final Uint8List bytes;
  final bool isImage;
  int get length => bytes.lengthInBytes;

  String get size => length >= 1024 * 1024
      ? '${(length / (1024 * 1024)).toStringAsFixed(1)} MB'
      : '${(length / 1024).ceil()} KB';
}

class Entry {
  Entry(this.author, this.text, [this.attachment]);
  final String author, text;
  final Attachment? attachment;
  final time = TimeOfDay.now();
}

class OrtooStore extends ChangeNotifier {
  OrtooStore(String? initialTheme)
    : theme = OrtooTheme.values.firstWhere(
        (option) => option.name == initialTheme,
        orElse: () => OrtooTheme.forest,
      );
  OrtooTheme theme;
  final communities = [
    Community(
      'Аяллын өртөө',
      'Аялал',
      'Маршрут, зураг, амралтын өдрийн төлөвлөгөөгөө хуваалцаарай.',
      members: 2400,
      joined: true,
    ),
    Community(
      'Технологийн өртөө',
      'Технологи',
      'Программчлал, хиймэл оюун болон шинэ төслүүдийн талаар ярилцъя.',
      members: 935,
    ),
    Community(
      'Номын булан',
      'Ном',
      'Уншсан номоо хэлэлцэж, дараагийн унших номоо олоорой.',
      members: 612,
    ),
  ];
  final direct = <String, List<Entry>>{
    'Номин': [Entry('Номин', 'Зураг дээрх газар гоё байгаа биз?')],
    'Тэмүүлэн': [Entry('Тэмүүлэн', 'Бямба гарагт уулзъя!')],
    'Билгүүн': [Entry('Билгүүн', 'Чамд нэг линк явуулъя.')],
    'Ану': [Entry('Ану', 'Баярлалаа ✦')],
  };
  final memberHandles = const {
    'Номин': 'nomin',
    'Тэмүүлэн': 'temuulen',
    'Билгүүн': 'bilguun',
    'Ану': 'anu',
    'Саруул': 'saruul',
    'Энхжин': 'enkhjin',
    'Мөнх-Оргил': 'munkhorgil',
    'Хулан': 'khulan',
  };
  final sentRequests = <String>{};
  final incomingRequests = {'Хулан'};

  void acceptRequest(String member) => update(() {
    if (incomingRequests.remove(member)) {
      direct.putIfAbsent(member, () => []);
    }
  });

  final channels = <(Community, String), List<Entry>>{};
  final posts = [Entry('Марал Бат', 'Өглөө бүр өөрийн гэсэн өнгөтэй.')];
  String name = 'Марал Бат';
  String bio = 'Жижиг мөчүүдээс том аз жаргал.';
  Community? voiceRoom;
  bool muted = true;
  bool notifications = true;
  final invited = <String>{};

  List<Entry> messages(Community room, String channel) => channels.putIfAbsent(
    (room, channel),
    () => [
      if (room == communities.first && channel == 'ерөнхий') ...[
        Entry('Тэмүүлэн', 'Амралтын өдөр хаашаа аялах вэ?'),
        Entry('Номин', 'Богд уул гоё байгаа шүү!'),
        Entry('Марал', 'Би нэгдэнэ ээ!'),
      ],
    ],
  );

  void update(VoidCallback action) {
    action();
    notifyListeners();
  }

  void changeTheme(OrtooTheme value) => update(() {
    theme = value;
    platform.saveTheme(value.name);
  });
}

class OrtooApp extends StatefulWidget {
  const OrtooApp({super.key, this.initialTheme});
  final String? initialTheme;
  @override
  State<OrtooApp> createState() => _OrtooAppState();
}

class _OrtooAppState extends State<OrtooApp> {
  late final store = OrtooStore(widget.initialTheme);

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => MaterialApp(
      title: 'Өртөө Community',
      debugShowCheckedModeBanner: false,
      theme: store.theme.data,
      home: Home(store: store),
    ),
  );
}

void open(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

class Home extends StatefulWidget {
  const Home({super.key, required this.store});
  final OrtooStore store;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  Community? selection;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final joined = store.communities.where((room) => room.joined).toList();
    final room = selection ?? joined.first;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(['Өртөө Community', 'Хувийн яриа', 'Миний булан'][tab]),
        actions: [
          if (tab == 0) ...[
            IconButton(
              tooltip: 'Өртөө хайх',
              icon: const Icon(Icons.search),
              onPressed: () => open(context, Discover(store: store)),
            ),
            IconButton(
              tooltip: 'Мэдэгдэл',
              icon: const Icon(Icons.notifications_none),
              onPressed: () => open(context, Alerts(store: store)),
            ),
          ],
          if (tab == 1)
            IconButton(
              tooltip: 'Онлайн яриа',
              icon: const Icon(Icons.cloud_outlined),
              onPressed: () => open(context, const FirebaseCommunity()),
            ),
          if (tab == 1)
            IconButton(
              tooltip: 'Найз нэмэх',
              icon: const Icon(Icons.person_add_alt_1_outlined),
              onPressed: () => open(context, FindFriends(store: store)),
            ),
          if (tab == 2)
            IconButton(
              tooltip: 'Тохиргоо',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => open(context, Settings(store: store)),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: switch (tab) {
              1 => Conversations(store: store),
              2 => Profile(store: store),
              _ => Row(
                children: [
                  SizedBox(
                    width: 66,
                    child: ColoredBox(
                      color: scheme.surfaceContainerLow,
                      child: ListView(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        children: [
                          for (final item in joined)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: IconButton.filledTonal(
                                tooltip: item.name,
                                isSelected: identical(item, room),
                                selectedIcon: Icon(
                                  Icons.hub,
                                  color: scheme.primary,
                                ),
                                icon: Text(item.name.characters.first),
                                onPressed: () =>
                                    setState(() => selection = item),
                              ),
                            ),
                          IconButton(
                            tooltip: 'Өртөө үүсгэх',
                            icon: const Icon(Icons.add),
                            onPressed: () =>
                                open(context, CreateRoom(store: store)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Text(
                          room.name,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        Text(
                          '${room.members} гишүүн',
                          style: TextStyle(color: scheme.primary),
                        ),
                        const SizedBox(height: 14),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(room.description),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text('ТЕКСТ СУВГУУД'),
                        for (final channel in [
                          'ерөнхий',
                          'зарлал',
                          'аяллын-зураг',
                          'маршрут-санаа',
                        ])
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.tag),
                            title: Text(channel),
                            onTap: () => open(
                              context,
                              Chat(
                                store: store,
                                title: '# $channel',
                                subtitle: room.name,
                                entries: store.messages(room, channel),
                              ),
                            ),
                          ),
                        const SizedBox(height: 14),
                        const Text('ДУУТ СУВАГ'),
                        Tile(
                          icon: Icons.volume_up_outlined,
                          title: 'Галын дэргэд',
                          subtitle: identical(store.voiceRoom, room)
                              ? 'Холбогдсон'
                              : '3 хүн ярилцаж байна',
                          onTap: () => showVoice(context, store, room),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            },
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.hub_outlined),
            label: 'Өртөөнүүд',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Яриа',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Миний булан',
          ),
        ],
      ),
    );
  }
}

class Conversations extends StatefulWidget {
  const Conversations({super.key, required this.store});
  final OrtooStore store;

  @override
  State<Conversations> createState() => _ConversationsState();
}

class _ConversationsState extends State<Conversations> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final friends = store.direct.keys
        .where(
          (name) =>
              name.toLowerCase().contains(query) ||
              (store.memberHandles[name] ?? '').contains(query),
        )
        .toList();
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          onChanged: (value) =>
              setState(() => query = value.trim().toLowerCase()),
          decoration: const InputDecoration(
            hintText: 'Найз эсвэл яриа хайх',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 20),
        Text('НАЙЗУУД', style: theme.textTheme.labelLarge),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            for (final name in friends)
              Tooltip(
                message: name,
                child: IconButton.filledTonal(
                  onPressed: () =>
                      open(context, MemberProfile(store: store, name: name)),
                  icon: Text(name.characters.first),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (friends.isEmpty) const ListTile(title: Text('Яриа олдсонгүй.')),
        for (final name in friends) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(child: Text(name.characters.first)),
            title: Text(name),
            subtitle: Text(
              store.direct[name]!.lastOrNull?.text ?? 'Яриа эхлүүлэх',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => open(
              context,
              Chat(store: store, title: name, entries: store.direct[name]!),
            ),
          ),
          const Divider(),
        ],
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: () => open(context, FindFriends(store: store)),
          icon: const Icon(Icons.person_add_alt_1_outlined),
          label: const Text('Найз нэмэх'),
        ),
      ],
    );
  }
}

class FindFriends extends StatefulWidget {
  const FindFriends({super.key, required this.store});
  final OrtooStore store;

  @override
  State<FindFriends> createState() => _FindFriendsState();
}

class _FindFriendsState extends State<FindFriends> {
  String query = '';

  @override
  Widget build(BuildContext context) => PageShell(
    title: 'Найз нэмэх',
    child: ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final members = store.memberHandles.entries
            .where(
              (member) =>
                  member.key.toLowerCase().contains(query) ||
                  '@${member.value}'.contains(query),
            )
            .toList();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              onChanged: (value) =>
                  setState(() => query = value.trim().toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Нэр эсвэл @хэрэглэгчийн нэр',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            if (members.isEmpty)
              const ListTile(title: Text('Хэрэглэгч олдсонгүй.')),
            for (final member in members)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text(member.key.characters.first)),
                title: Text(member.key),
                subtitle: Text('@${member.value}'),
                trailing: store.sentRequests.contains(member.key)
                    ? const Text('Хүсэлт илгээсэн')
                    : FriendAction(store: store, name: member.key),
                onTap: () => open(
                  context,
                  MemberProfile(store: store, name: member.key),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class FriendAction extends StatelessWidget {
  const FriendAction({super.key, required this.store, required this.name});
  final OrtooStore store;
  final String name;

  @override
  Widget build(BuildContext context) {
    if (store.direct.containsKey(name)) return const Text('Найз');
    if (store.incomingRequests.contains(name)) {
      return TextButton(
        onPressed: () => store.acceptRequest(name),
        child: const Text('Хүлээн авах'),
      );
    }
    if (store.sentRequests.contains(name)) {
      return TextButton(
        onPressed: () => store.update(() => store.sentRequests.remove(name)),
        child: const Text('Цуцлах'),
      );
    }
    return TextButton(
      onPressed: () => store.update(() => store.sentRequests.add(name)),
      child: const Text('Хүсэлт илгээх'),
    );
  }
}

class MemberProfile extends StatelessWidget {
  const MemberProfile({super.key, required this.store, required this.name});
  final OrtooStore store;
  final String name;

  @override
  Widget build(BuildContext context) => PageShell(
    title: 'Профайл',
    child: ListenableBuilder(
      listenable: store,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircleAvatar(radius: 36, child: Text(name.characters.first)),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (store.memberHandles[name] case final handle?)
            Text('@$handle', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          if (store.direct[name] case final entries?)
            FilledButton.icon(
              onPressed: () => open(
                context,
                Chat(store: store, title: name, entries: entries),
              ),
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Яриа нээх'),
            )
          else ...[
            if (store.sentRequests.contains(name))
              const Text('Хүсэлт илгээсэн', textAlign: TextAlign.center),
            Center(
              child: FriendAction(store: store, name: name),
            ),
          ],
        ],
      ),
    ),
  );
}

class Tile extends StatelessWidget {
  const Tile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    child: ListTile(
      leading: CircleAvatar(child: Icon(icon, size: 20)),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing:
          trailing ?? (onTap == null ? null : const Icon(Icons.chevron_right)),
      onTap: onTap,
    ),
  );
}

class PageShell extends StatelessWidget {
  const PageShell({
    super.key,
    required this.title,
    required this.child,
    this.actions,
  });
  final String title;
  final Widget child;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: actions),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: child,
        ),
      ),
    ),
  );
}

class Discover extends StatefulWidget {
  const Discover({super.key, required this.store});
  final OrtooStore store;
  @override
  State<Discover> createState() => _DiscoverState();
}

class _DiscoverState extends State<Discover> {
  String query = '';
  String category = 'Бүгд';

  @override
  Widget build(BuildContext context) {
    final results = widget.store.communities.where(
      (room) =>
          !room.inviteOnly &&
          room.name.toLowerCase().contains(query) &&
          (category == 'Бүгд' || category == room.category),
    );
    return PageShell(
      title: 'Өртөө хайх',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            onChanged: (value) =>
                setState(() => query = value.trim().toLowerCase()),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Өртөөний нэр хайх',
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final item in ['Бүгд', 'Технологи', 'Аялал', 'Ном', 'Бусад'])
                ChoiceChip(
                  label: Text(item),
                  selected: item == category,
                  onSelected: (_) => setState(() => category = item),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (results.isEmpty) const Text('Тохирох өртөө олдсонгүй.'),
          for (final room in results)
            Tile(
              icon: Icons.explore_outlined,
              title: room.name,
              subtitle: '${room.members} гишүүн · ${room.category}',
              onTap: () =>
                  open(context, RoomIntro(store: widget.store, room: room)),
            ),
          OutlinedButton.icon(
            onPressed: () => open(context, CreateRoom(store: widget.store)),
            icon: const Icon(Icons.add),
            label: const Text('Өртөө үүсгэх'),
          ),
        ],
      ),
    );
  }
}

class RoomIntro extends StatelessWidget {
  const RoomIntro({super.key, required this.store, required this.room});
  final OrtooStore store;
  final Community room;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => PageShell(
      title: room.name,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Tile(
            icon: Icons.explore,
            title: room.name,
            subtitle: '${room.members} гишүүн',
          ),
          Text(room.description),
          const SizedBox(height: 24),
          Text('Сувгууд', style: Theme.of(context).textTheme.titleLarge),
          const Tile(
            icon: Icons.tag,
            title: 'ерөнхий',
            subtitle: 'Чөлөөт хэлэлцүүлэг',
          ),
          const Tile(icon: Icons.photo_outlined, title: 'аяллын-зураг'),
          const SizedBox(height: 16),
          Text('Дүрэм', style: Theme.of(context).textTheme.titleLarge),
          const Text(
            'Бусдыг хүндэлж, хувийн мэдээллийг зөвшөөрөлгүй түгээхгүй байх.',
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () {
              final wasMember = room.joined;
              store.update(() => room.joined = true);
              if (wasMember) {
                open(
                  context,
                  Chat(
                    store: store,
                    title: '# ерөнхий',
                    subtitle: room.name,
                    entries: store.messages(room, 'ерөнхий'),
                  ),
                );
              } else {
                open(
                  context,
                  PageShell(
                    title: 'Тавтай морил',
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Tile(
                          icon: Icons.check_circle_outline,
                          title: 'Та гишүүн боллоо',
                          subtitle: room.name,
                        ),
                        Tile(
                          icon: Icons.tag,
                          title: 'ерөнхий',
                          subtitle: 'Мэндлээд ярианд оролцоорой.',
                          onTap: () => open(
                            context,
                            Chat(
                              store: store,
                              title: '# ерөнхий',
                              subtitle: room.name,
                              entries: store.messages(room, 'ерөнхий'),
                            ),
                          ),
                        ),
                        Tile(
                          icon: Icons.volume_up,
                          title: 'Галын дэргэд',
                          onTap: () => showVoice(context, store, room),
                        ),
                      ],
                    ),
                  ),
                );
              }
            },
            child: Text(room.joined ? '#ерөнхий рүү орох' : 'Өртөөнд нэгдэх'),
          ),
        ],
      ),
    ),
  );
}

class CreateRoom extends StatefulWidget {
  const CreateRoom({super.key, required this.store});
  final OrtooStore store;
  @override
  State<CreateRoom> createState() => _CreateRoomState();
}

class _CreateRoomState extends State<CreateRoom> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final description = TextEditingController();
  bool inviteOnly = false;
  String category = 'Бусад';

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageShell(
    title: 'Өртөө үүсгэх',
    child: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: name,
            maxLength: 50,
            decoration: const InputDecoration(labelText: 'Өртөөний нэр'),
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Нэр оруулна уу.' : null,
          ),
          TextFormField(
            controller: description,
            maxLines: 3,
            maxLength: 240,
            decoration: const InputDecoration(labelText: 'Танилцуулга'),
          ),
          DropdownButtonFormField<String>(
            initialValue: category,
            decoration: const InputDecoration(labelText: 'Ангилал'),
            items: [
              for (final item in ['Аялал', 'Технологи', 'Ном', 'Бусад'])
                DropdownMenuItem(value: item, child: Text(item)),
            ],
            onChanged: (value) => category = value!,
          ),
          SwitchListTile(
            title: const Text('Урилгатай'),
            value: inviteOnly,
            onChanged: (value) => setState(() => inviteOnly = value),
          ),
          FilledButton(
            onPressed: () {
              if (!form.currentState!.validate()) return;
              widget.store.update(
                () => widget.store.communities.add(
                  Community(
                    name.text.trim(),
                    category,
                    description.text.trim(),
                    joined: true,
                    inviteOnly: inviteOnly,
                  ),
                ),
              );
              Navigator.pop(context);
            },
            child: const Text('Үүсгэх'),
          ),
        ],
      ),
    ),
  );
}

class Chat extends StatefulWidget {
  const Chat({
    super.key,
    required this.store,
    required this.title,
    required this.entries,
    this.subtitle,
  });
  final OrtooStore store;
  final String title;
  final String? subtitle;
  final List<Entry> entries;

  @override
  State<Chat> createState() => _ChatState();
}

class _ChatState extends State<Chat> {
  final input = TextEditingController();
  Attachment? pending;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void send() {
    final value = input.text.trim();
    if (value.isEmpty && pending == null) return;
    widget.store.update(
      () => widget.entries.add(Entry(widget.store.name, value, pending)),
    );
    input.clear();
    setState(() => pending = null);
  }

  @override
  Widget build(BuildContext context) => PageShell(
    title: widget.title,
    actions: [
      if (widget.store.direct.containsKey(widget.title))
        IconButton(
          tooltip: 'Профайл',
          icon: const Icon(Icons.person_outline),
          onPressed: () => open(
            context,
            MemberProfile(store: widget.store, name: widget.title),
          ),
        ),
    ],
    child: ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => Column(
        children: [
          if (widget.subtitle case final subtitle?)
            Padding(padding: const EdgeInsets.all(8), child: Text(subtitle)),
          Expanded(
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: widget.entries.length,
              itemBuilder: (context, i) => MessageCard(
                entry: widget.entries[widget.entries.length - i - 1],
              ),
            ),
          ),
          if (pending case final attachment?)
            ListTile(
              leading: const Icon(Icons.attach_file),
              title: Text(attachment.name),
              subtitle: Text(attachment.size),
              trailing: IconButton(
                tooltip: 'Хавсралтыг хасах',
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => pending = null),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Хавсралт нэмэх',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () async {
                    final selected = await pickAttachment(context);
                    if (mounted && selected != null) {
                      setState(() => pending = selected);
                    }
                  },
                ),
                Expanded(
                  child: TextField(
                    controller: input,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => send(),
                    decoration: const InputDecoration(hintText: 'Мессеж бичих'),
                  ),
                ),
                IconButton.filled(
                  tooltip: 'Илгээх',
                  icon: const Icon(Icons.arrow_upward),
                  onPressed: send,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class MessageCard extends StatelessWidget {
  const MessageCard({super.key, required this.entry});
  final Entry entry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(child: Text(entry.author.characters.first)),
        const SizedBox(width: 12),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entry.author}   ${entry.time.format(context)}',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  if (entry.text.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(entry.text),
                    ),
                  if (entry.attachment case final attachment?) ...[
                    if (attachment.isImage)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            attachment.bytes,
                            height: 150,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                    Text('${attachment.name} · ${attachment.size}'),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

Future<Attachment?> pickAttachment(BuildContext context) =>
    showModalBottomSheet<Attachment>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => const AttachmentSheet(),
    );

class AttachmentSheet extends StatefulWidget {
  const AttachmentSheet({super.key});
  @override
  State<AttachmentSheet> createState() => _AttachmentSheetState();
}

class _AttachmentSheetState extends State<AttachmentSheet> {
  bool images = true;
  bool busy = false;
  String? error;

  Future<void> choose() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final file = images
          ? await ImagePicker().pickImage(
              source: ImageSource.gallery,
              maxWidth: 1600,
            )
          : await platform.pickFile();
      if (!mounted || file == null) return;
      final size = await file.length();
      if (size > 20 * 1024 * 1024) {
        throw const FormatException('20 MB хүртэл хэмжээтэй файл сонгоно уу.');
      }
      final bytes = await file.readAsBytes();
      if (mounted) {
        Navigator.pop(context, Attachment(file.name, bytes, isImage: images));
      }
    } catch (exception) {
      if (mounted) {
        setState(
          () => error = switch (exception) {
            FormatException(:final message) => message,
            UnsupportedError() => 'Файл сонголтыг вэб хувилбараар ашиглана уу.',
            _ => 'Хавсралт нээхэд алдаа гарлаа. Дахин оролдоно уу.',
          },
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Хавсралт', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 14),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                label: Text('Зураг'),
                icon: Icon(Icons.photo_outlined),
              ),
              ButtonSegment(
                value: false,
                label: Text('Файл'),
                icon: Icon(Icons.attach_file),
              ),
            ],
            selected: {images},
            onSelectionChanged: busy
                ? null
                : (values) => setState(() {
                    images = values.first;
                    error = null;
                  }),
          ),
          const SizedBox(height: 16),
          Tile(
            icon: images ? Icons.photo_library_outlined : Icons.folder_open,
            title: images ? 'Зургийн сан' : 'Төхөөрөмжийн файл',
            subtitle: images
                ? 'Зураг сонгож урьдчилан харах'
                : 'PDF, DOCX болон бусад файл',
            onTap: busy ? null : choose,
          ),
          if (busy) const LinearProgressIndicator(),
          if (error case final message?) Text(message),
        ],
      ),
    ),
  );
}

void showVoice(BuildContext context, OrtooStore store, Community room) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final connected = identical(store.voiceRoom, room);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Галын дэргэд',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('Урих'),
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (context) => ListenableBuilder(
                          listenable: store,
                          builder: (context, _) => SimpleDialog(
                            title: const Text('Дуут өрөөнд урих'),
                            children: [
                              for (final user in store.direct.keys)
                                SimpleDialogOption(
                                  onPressed: store.invited.contains(user)
                                      ? null
                                      : () => store.update(
                                          () => store.invited.add(user),
                                        ),
                                  child: Text(
                                    store.invited.contains(user)
                                        ? '✓ $user · Урьсан'
                                        : '+ $user',
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Text('${room.name} · ${connected ? 4 : 3} оролцогч'),
                const SizedBox(height: 12),
                const Tile(
                  icon: Icons.graphic_eq,
                  title: 'Номин',
                  subtitle: 'Ярьж байна',
                ),
                const Tile(
                  icon: Icons.headphones,
                  title: 'Тэмүүлэн',
                  subtitle: 'Сонсож байна',
                ),
                const Tile(
                  icon: Icons.mic_off,
                  title: 'Билгүүн',
                  subtitle: 'Микрофон хаалттай',
                ),
                if (connected)
                  Tile(
                    icon: store.muted ? Icons.mic_off : Icons.mic,
                    title: store.name,
                    subtitle: store.muted
                        ? 'Микрофон хаалттай'
                        : 'Микрофон нээлттэй',
                    onTap: () => store.update(() => store.muted = !store.muted),
                  ),
                FilledButton.icon(
                  icon: Icon(connected ? Icons.call_end : Icons.headphones),
                  onPressed: () => store.update(() {
                    store.voiceRoom = connected ? null : room;
                    store.muted = true;
                    if (connected) store.invited.clear();
                  }),
                  label: Text(
                    connected ? 'Дуут өрөөнөөс гарах' : 'Дуут сувагт нэгдэх',
                  ),
                ),
                const Text(
                  'Дуут өрөөний жишээ горим',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class Profile extends StatelessWidget {
  const Profile({super.key, required this.store});
  final OrtooStore store;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Tile(
        icon: Icons.person_outline,
        title: store.name,
        subtitle: store.bio,
        onTap: () => open(context, EditProfile(store: store)),
      ),
      FilledButton.icon(
        icon: const Icon(Icons.add),
        label: const Text('Шинэ нийтлэл'),
        onPressed: () => open(context, CreatePost(store: store)),
      ),
      const SizedBox(height: 20),
      Text('Нийтлэлүүд', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      for (final entry in store.posts.reversed) MessageCard(entry: entry),
    ],
  );
}

class EditProfile extends StatefulWidget {
  const EditProfile({super.key, required this.store});
  final OrtooStore store;
  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  late final name = TextEditingController(text: widget.store.name);
  late final bio = TextEditingController(text: widget.store.bio);
  final form = GlobalKey<FormState>();

  @override
  void dispose() {
    name.dispose();
    bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageShell(
    title: 'Профайл засах',
    child: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: CircleAvatar(
              radius: 36,
              child: Text(widget.store.name.characters.first),
            ),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Нэр'),
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Нэр оруулна уу.' : null,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: bio,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Танилцуулга'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            child: const Text('Хадгалах'),
            onPressed: () {
              if (!form.currentState!.validate()) return;
              widget.store.update(() {
                widget.store.name = name.text.trim();
                widget.store.bio = bio.text.trim();
              });
              Navigator.pop(context);
            },
          ),
        ],
      ),
    ),
  );
}

class CreatePost extends StatefulWidget {
  const CreatePost({super.key, required this.store});
  final OrtooStore store;
  @override
  State<CreatePost> createState() => _CreatePostState();
}

class _CreatePostState extends State<CreatePost> {
  final input = TextEditingController();
  Attachment? selected;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageShell(
    title: 'Шинэ нийтлэл',
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: input,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Өнөөдөр юу сонин байна?',
          ),
        ),
        const SizedBox(height: 14),
        if (selected case final attachment?)
          Tile(
            icon: Icons.attach_file,
            title: attachment.name,
            subtitle: attachment.size,
            trailing: IconButton(
              tooltip: 'Хасах',
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => selected = null),
            ),
          ),
        OutlinedButton.icon(
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Хавсралт нэмэх'),
          onPressed: () async {
            final attachment = await pickAttachment(context);
            if (mounted && attachment != null) {
              setState(() => selected = attachment);
            }
          },
        ),
        FilledButton(
          child: const Text('Нийтлэх'),
          onPressed: () {
            final value = input.text.trim();
            if (value.isEmpty && selected == null) return;
            widget.store.update(
              () => widget.store.posts.add(
                Entry(widget.store.name, value, selected),
              ),
            );
            Navigator.pop(context);
          },
        ),
      ],
    ),
  );
}

class Settings extends StatelessWidget {
  const Settings({super.key, required this.store});
  final OrtooStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => PageShell(
      title: 'Тохиргоо',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Tile(
            icon: Icons.person_outline,
            title: store.name,
            subtitle: store.bio,
            onTap: () => open(context, EditProfile(store: store)),
          ),
          Tile(
            icon: Icons.palette_outlined,
            title: 'Харагдац',
            subtitle: store.theme.label,
            onTap: () => open(context, Appearance(store: store)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Апп доторх мэдэгдэл'),
            value: store.notifications,
            onChanged: (value) =>
                store.update(() => store.notifications = value),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.mic_none),
            title: const Text('Микрофон'),
            subtitle: const Text('Одоогийн дуут өрөө'),
            value: !store.muted,
            onChanged: store.voiceRoom == null
                ? null
                : (value) => store.update(() => store.muted = !value),
          ),
          const Tile(icon: Icons.language, title: 'Хэл', subtitle: 'Монгол'),
        ],
      ),
    ),
  );
}

class Appearance extends StatelessWidget {
  const Appearance({super.key, required this.store});
  final OrtooStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => PageShell(
      title: 'Өнгөний горим',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 184,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final option in OrtooTheme.values)
                Semantics(
                  selected: store.theme == option,
                  button: true,
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: store.theme == option
                            ? Theme.of(context).colorScheme.primary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: InkWell(
                      onTap: () => store.changeTheme(option),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Color(option.background),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        for (final width in [
                                          double.infinity,
                                          80.0,
                                          52.0,
                                        ])
                                          Container(
                                            width: width,
                                            height: 9,
                                            margin: const EdgeInsets.only(
                                              bottom: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Color(
                                                width == 52
                                                    ? option.accent
                                                    : option.panel,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              option.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              store.theme == option ? '✓ Сонгосон' : 'Сонгох',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Дуусгах'),
          ),
        ],
      ),
    ),
  );
}

class Alerts extends StatelessWidget {
  const Alerts({super.key, required this.store});
  final OrtooStore store;

  @override
  Widget build(BuildContext context) => PageShell(
    title: 'Мэдэгдэл',
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!store.notifications)
          const Text('Апп доторх мэдэгдэл хаалттай.')
        else ...[
          Tile(
            icon: Icons.chat_outlined,
            title: 'Номин танд бичлээ',
            subtitle: store.direct['Номин']!.first.text,
            onTap: () => open(
              context,
              Chat(
                store: store,
                title: 'Номин',
                entries: store.direct['Номин']!,
              ),
            ),
          ),
          Tile(
            icon: Icons.alternate_email,
            title: 'Тэмүүлэн таныг дурдлаа',
            subtitle: '#ерөнхий',
            onTap: () => open(
              context,
              Chat(
                store: store,
                title: '# ерөнхий',
                entries: store.messages(store.communities.first, 'ерөнхий'),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
