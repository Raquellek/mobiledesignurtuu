import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<FirebaseApp> connectFirebase() async {
  if (Firebase.apps.isNotEmpty) return Firebase.app();
  final config = jsonDecode(
    await rootBundle.loadString('android/app/google-services.json'),
  ) as Map<String, dynamic>;
  final project = config['project_info'];
  final client = (config['client'] as List).firstWhere(
    (item) =>
        item['client_info']['android_client_info']['package_name'] ==
        'com.example.ortoo_community',
  );
  return Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: client['api_key'][0]['current_key'] as String,
      appId: client['client_info']['mobilesdk_app_id'] as String,
      messagingSenderId: project['project_number'] as String,
      projectId: project['project_id'] as String,
    ),
  );
}

class FirebaseCommunity extends StatefulWidget {
  const FirebaseCommunity({super.key});

  @override
  State<FirebaseCommunity> createState() => _FirebaseCommunityState();
}

class _FirebaseCommunityState extends State<FirebaseCommunity> {
  late final connection = connectFirebase();
  late final authEvents = FirebaseAuth.instance.authStateChanges();
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> perform(Future<void> Function() operation) async {
    setState(() => busy = true);
    try {
      await operation();
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Үйлдэл амжилтгүй: ${error.code}')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: connection,
    builder: (context, startup) {
      if (startup.hasError) {
        return Scaffold(
          appBar: AppBar(title: const Text('Онлайн яриа')),
          body: const Center(child: Text('Firebase-д холбогдсонгүй.')),
        );
      }
      if (!startup.hasData) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return StreamBuilder(
        stream: authEvents,
        builder: (context, session) {
          final user = session.data;
          if (user != null) {
            return _Contacts(key: ValueKey(user.uid), user: user);
          }
          return Scaffold(
            appBar: AppBar(title: const Text('Онлайн яриа')),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: email,
                  decoration: const InputDecoration(labelText: 'Имэйл'),
                ),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Нууц үг'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => perform(() async {
                          await FirebaseAuth.instance
                              .signInWithEmailAndPassword(
                                email: email.text.trim(),
                                password: password.text,
                              );
                          password.clear();
                        }),
                  child: const Text('Нэвтрэх'),
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => perform(() async {
                          await FirebaseAuth.instance
                              .createUserWithEmailAndPassword(
                                email: email.text.trim(),
                                password: password.text,
                              );
                          password.clear();
                        }),
                  child: const Text('Бүртгүүлэх'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

class _Contacts extends StatefulWidget {
  const _Contacts({super.key, required this.user});
  final User user;

  @override
  State<_Contacts> createState() => _ContactsState();
}

class _ContactsState extends State<_Contacts> {
  final profiles = FirebaseFirestore.instance.collection('profiles');
  final chats = FirebaseFirestore.instance.collection('directChats');
  final name = TextEditingController();
  String search = '';
  bool busy = false;

  String get uid => widget.user.uid;
  late final ownProfile = profiles.doc(uid).snapshots();
  late final relationships = chats
      .where('members', arrayContains: uid)
      .snapshots();
  late final directory = profiles.orderBy('name').limit(100).snapshots();

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> change(Future<void> Function() operation) async {
    setState(() => busy = true);
    try {
      await operation();
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Үйлдэл амжилтгүй: ${error.code}')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Онлайн найзууд'),
      actions: [
        IconButton(
          tooltip: 'Гарах',
          onPressed: busy ? null : () => change(FirebaseAuth.instance.signOut),
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: StreamBuilder(
      stream: ownProfile,
      builder: (context, profile) {
        if (profile.hasError) {
          return const Center(child: Text('Профайл унших боломжгүй.'));
        }
        if (!profile.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final currentName = profile.data!.data()?['name'] as String?;
        if (currentName == null) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: name,
                maxLength: 50,
                decoration: const InputDecoration(labelText: 'Харагдах нэр'),
              ),
              FilledButton(
                onPressed: busy
                    ? null
                    : () {
                        final displayName = name.text.trim();
                        if (displayName.isEmpty) return;
                        change(
                          () => profiles.doc(uid).set({'name': displayName}),
                        );
                      },
                child: const Text('Профайл үүсгэх'),
              ),
            ],
          );
        }
        return StreamBuilder(
          stream: relationships,
          builder: (context, relations) {
            if (relations.hasError) {
              return const Center(child: Text('Хүсэлтүүдийг унших боломжгүй.'));
            }
            if (!relations.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return StreamBuilder(
              stream: directory,
              builder: (context, people) {
                if (people.hasError) {
                  return const Center(
                    child: Text('Гишүүдийг унших боломжгүй.'),
                  );
                }
                if (!people.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final byId = {
                  for (final room in relations.data!.docs) room.id: room,
                };
                final matches = people.data!.docs
                    .where(
                      (person) =>
                          person.id != uid &&
                          (person['name'] as String).toLowerCase().contains(
                            search,
                          ),
                    )
                    .toList();
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    TextField(
                      onChanged: (value) =>
                          setState(() => search = value.trim().toLowerCase()),
                      decoration: const InputDecoration(
                        labelText: 'Нэрээр хайх',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    if (matches.isEmpty)
                      const ListTile(title: Text('Хэрэглэгч олдсонгүй.')),
                    for (final person in matches)
                      Builder(
                        builder: (context) {
                          final members = [uid, person.id]..sort();
                          final id = members.join('_');
                          final chat = byId[id];
                          final ref = chats.doc(id);
                          final accepted = chat?.data()['accepted'] == true;
                          final incoming =
                              chat != null && chat.data()['sender'] != uid;
                          return ListTile(
                            title: Text(person['name'] as String),
                            trailing: TextButton(
                              onPressed: busy
                                  ? null
                                  : () {
                                      if (accepted) {
                                        Navigator.push<void>(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => _OnlineChat(
                                              room: ref,
                                              uid: uid,
                                              title: person['name'] as String,
                                            ),
                                          ),
                                        );
                                      } else if (incoming) {
                                        change(
                                          () => ref.update({'accepted': true}),
                                        );
                                      } else if (chat != null) {
                                        change(ref.delete);
                                      } else {
                                        change(
                                          () => ref.set({
                                            'members': members,
                                            'sender': uid,
                                            'accepted': false,
                                          }),
                                        );
                                      }
                                    },
                              child: Text(
                                accepted
                                    ? 'Чатлах'
                                    : incoming
                                    ? 'Хүлээн авах'
                                    : chat != null
                                    ? 'Хүсэлт цуцлах'
                                    : 'Хүсэлт илгээх',
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                );
              },
            );
          },
        );
      },
    ),
  );
}

class _OnlineChat extends StatefulWidget {
  const _OnlineChat({
    required this.room,
    required this.uid,
    required this.title,
  });
  final DocumentReference<Map<String, dynamic>> room;
  final String uid;
  final String title;

  @override
  State<_OnlineChat> createState() => _OnlineChatState();
}

class _OnlineChatState extends State<_OnlineChat> {
  final input = TextEditingController();
  bool sending = false;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty || sending) return;
    setState(() => sending = true);
    try {
      await widget.room.collection('messages').add({
        'sender': widget.uid,
        'text': text,
        'sentAt': FieldValue.serverTimestamp(),
      });
      if (mounted && input.text.trim() == text) input.clear();
    } on FirebaseException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Мессеж илгээж чадсангүй.')),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: StreamBuilder(
              stream: widget.room
                  .collection('messages')
                  .orderBy('sentAt', descending: true)
                  .limit(100)
                  .snapshots(),
              builder: (context, messages) {
                if (messages.hasError) {
                  return const Center(child: Text('Мессеж унших боломжгүй.'));
                }
                if (!messages.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ListView(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final item in messages.data!.docs)
                      Align(
                        alignment: item['sender'] == widget.uid
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Text(item['text'] as String),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: input,
                    maxLength: 2000,
                    decoration: const InputDecoration(
                      hintText: 'Мессеж бичих',
                      counterText: '',
                    ),
                  ),
                ),
                IconButton(
                  onPressed: sending ? null : send,
                  tooltip: 'Илгээх',
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
