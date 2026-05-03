import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../ai/agent_provider.dart';
import '../ai/sema_reply.dart';
import '../ai/symptom_agent.dart';
import '../data/conversation/chat_message.dart';
import '../data/conversation/conversation_store.dart';
import '../data/profile/bio_profile_store.dart';
import '../data/seed/first_aid_repo_provider.dart';
import '../domain/triage/triage_input.dart';
import '../i18n/locale_scope.dart';
import '../theme/tokens.dart';
import '../widgets/bio_profile_sheet.dart';
import '../widgets/first_aid_detail_sheet.dart';
import '../widgets/press_scale.dart';
import '../widgets/sema_reply_bubble.dart';
import 'nearby_screen.dart';

const String _defaultEmergencyNumber = '112';

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({super.key});

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final _scroll = ScrollController();

  SymptomAgent? _agent;
  ConversationStore? _store;
  int? _conversationId;
  Stream<List<ChatMessage>>? _stream;
  bool _thinking = false;
  bool _greeted = false;
  Object? _bootstrapError;

  @override
  void initState() {
    super.initState();
    BioProfileStore.instance.listenable.addListener(_onProfileChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    BioProfileStore.instance.listenable.removeListener(_onProfileChanged);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final results = await Future.wait([
        symptomAgentFuture(),
        ConversationStore.open(),
      ]);
      if (!mounted) return;
      final agent = results[0] as SymptomAgent;
      final store = results[1] as ConversationStore;
      final convId = await store.getOrCreateActive(
        profileLabel: BioProfileStore.instance.current?.displayName,
      );
      if (!mounted) return;
      setState(() {
        _agent = agent;
        _store = store;
        _conversationId = convId;
        _stream = store.watch(convId);
      });
      if (!BioProfileStore.instance.hasProfile) {
        await BioProfileSheet.show(context);
      }
      if (!mounted) return;
      await _ensureGreeting();
    } on Object catch (e, st) {
      // Surface the failure instead of stranding the user on the
      // booting spinner forever. Most common cause: a YAML asset wasn't
      // declared in pubspec.yaml so `rootBundle.loadString` throws.
      // ignore: avoid_print
      print('ConversationScreen bootstrap failed: $e\n$st');
      if (!mounted) return;
      setState(() => _bootstrapError = e);
    }
  }

  void _onProfileChanged() {
    if (!mounted) return;
    if (BioProfileStore.instance.hasProfile && !_greeted) {
      _ensureGreeting();
    }
  }

  Future<void> _ensureGreeting() async {
    if (_agent == null || _store == null || _conversationId == null) return;
    if (_greeted) return;
    final existing = await _store!.read(_conversationId!);
    if (existing.isNotEmpty) {
      _greeted = true;
      return;
    }
    final greet = _agent!.greeting(BioProfileStore.instance.current);
    await _store!.appendSemaReply(
      conversationId: _conversationId!,
      reply: greet,
    );
    _greeted = true;
    _scrollToBottomSoon();
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return;
    final agent = _agent;
    final store = _store;
    final convId = _conversationId;
    if (agent == null || store == null || convId == null) return;

    await store.appendUserMessage(conversationId: convId, text: text);
    setState(() => _thinking = true);
    _scrollToBottomSoon();

    int? replyId;
    try {
      await for (final turn in agent.respondStream(
        userText: text,
        profile: BioProfileStore.instance.current,
      )) {
        if (!mounted) return;
        if (replyId == null) {
          replyId = await store.appendSemaReply(
            conversationId: convId,
            reply: turn.reply,
          );
          setState(() => _thinking = false);
        } else {
          await store.updateSemaReply(
            conversationId: convId,
            messageId: replyId,
            reply: turn.reply,
          );
        }
        _scrollToBottomSoon();
      }
    } catch (_) {
      // Stream errored — leave whatever was last persisted in place.
    } finally {
      if (mounted) setState(() => _thinking = false);
    }
  }

  void _scrollToBottomSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _onCta(ReplyCta cta) async {
    switch (cta.kind) {
      case ReplyCtaKind.callEmergency:
        await _dialEmergency();
      case ReplyCtaKind.findHospital:
      case ReplyCtaKind.findClinic:
        await _openNearby();
      case ReplyCtaKind.openFirstAidEntry:
        if (cta.entryRef != null) await _onOpenEntry(cta.entryRef!);
      case ReplyCtaKind.none:
        break;
    }
  }

  Future<void> _dialEmergency() async {
    final uri = Uri(scheme: 'tel', path: _defaultEmergencyNumber);
    final ok = await launchUrl(uri);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Couldn't open the dialer. Please call $_defaultEmergencyNumber manually.",
          ),
        ),
      );
    }
  }

  Future<void> _openNearby() async {
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NearbyScreen()),
    );
  }

  Future<void> _onOpenEntry(String entryRef) async {
    final repo = await firstAidRepoFuture();
    final entry = repo.getById(entryRef);
    if (!mounted) return;
    if (entry == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('First-aid entry "$entryRef" not found.')),
      );
      return;
    }
    await FirstAidDetailSheet.show(context, entry: entry);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                _RoundIcon(
                  icon: PhosphorIconsRegular.caretLeft,
                  onTap: () => Navigator.of(context).pop(),
                ),
                const Expanded(
                  child: Column(
                    children: [
                      Text(
                        'Sema',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          color: SemaColors.ink,
                        ),
                      ),
                      SizedBox(height: 2),
                      _OnlineDot(),
                    ],
                  ),
                ),
                _ProfilePill(
                  onTap: () => BioProfileSheet.show(
                    context,
                    initial: BioProfileStore.instance.current,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _bootstrapError != null
                ? _BootError(error: _bootstrapError!)
                : (_agent == null || _stream == null)
                    ? const _BootingView()
                    : StreamBuilder<List<ChatMessage>>(
                        stream: _stream,
                        builder: (context, snap) {
                          final msgs = snap.data ?? const [];
                          return _Transcript(
                            msgs: msgs,
                            thinking: _thinking,
                            scroll: _scroll,
                            onCta: _onCta,
                            onOpenEntry: _onOpenEntry,
                          );
                        },
                      ),
          ),
          _Composer(
            onSend: _send,
            enabled: _agent != null && _stream != null && !_thinking,
          ),
        ],
      ),
    );
  }
}

class _BootError extends StatelessWidget {
  const _BootError({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              PhosphorIconsRegular.warning,
              size: 36, color: SemaColors.danger,
            ),
            const SizedBox(height: 12),
            const Text(
              "Couldn't start the chat",
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 16, fontWeight: FontWeight.w700,
                color: SemaColors.ink, letterSpacing: -0.2,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 12.5,
                color: SemaColors.inkMid,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BootingView extends StatelessWidget {
  const _BootingView();
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator.adaptive(),
          SizedBox(height: 12),
          Text(
            'Loading first-aid library...',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: SemaColors.inkMid,
            ),
          ),
        ],
      ),
    );
  }
}

class _Transcript extends StatelessWidget {
  const _Transcript({
    required this.msgs,
    required this.thinking,
    required this.scroll,
    required this.onCta,
    required this.onOpenEntry,
  });

  final List<ChatMessage> msgs;
  final bool thinking;
  final ScrollController scroll;
  final void Function(ReplyCta) onCta;
  final void Function(String) onOpenEntry;

  @override
  Widget build(BuildContext context) {
    if (msgs.isEmpty && !thinking) {
      return const _EmptyState();
    }
    final itemCount = msgs.length + (thinking ? 1 : 0);
    return ListView.separated(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      physics: const BouncingScrollPhysics(),
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, i) {
        if (thinking && i == msgs.length) {
          return const _TypingIndicator();
        }
        final m = msgs[i];
        return switch (m) {
          UserChatMessage() => _PlainBubble(
              text: m.text, fromMe: true, time: _hhmm(m.createdAt),
            ),
          SemaTextChatMessage() => _PlainBubble(
              text: m.text, fromMe: false, time: _hhmm(m.createdAt),
            ),
          SemaReplyChatMessage() => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SemaReplyBubble(
                  reply: m.reply,
                  onCtaTap: onCta,
                  onOpenEntry: onOpenEntry,
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    _hhmm(m.createdAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: SemaColors.inkSoft,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
        };
      },
    );
  }
}

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final hasProfile = BioProfileStore.instance.hasProfile;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              PhosphorIconsRegular.handHeart,
              size: 36, color: SemaColors.inkMid,
            ),
            const SizedBox(height: 12),
            Text(
              hasProfile
                  ? 'Tell Sema what is going on'
                  : 'Save your profile to start',
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: SemaColors.ink,
                letterSpacing: -0.2,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text(
              'Sema works fully offline. Nothing leaves this phone.',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: SemaColors.inkMid,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 11, 15, 12),
      constraints: const BoxConstraints(maxWidth: 90),
      decoration: const BoxDecoration(
        color: SemaColors.card,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
          bottomLeft: Radius.circular(6),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Dot(0),
          SizedBox(width: 4),
          _Dot(150),
          SizedBox(width: 4),
          _Dot(300),
        ],
      ),
    );
  }
}

class _Dot extends StatefulWidget {
  const _Dot(this.delayMs);
  final int delayMs;
  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _c.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.3, end: 1.0).animate(_c),
      child: Container(
        width: 6, height: 6,
        decoration: const BoxDecoration(
          color: SemaColors.inkMid, shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: const BoxDecoration(
          color: SemaColors.card, shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 17, color: SemaColors.ink),
      ),
    );
  }
}

class _ProfilePill extends StatelessWidget {
  const _ProfilePill({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<BioProfile?>(
      valueListenable: BioProfileStore.instance.listenable,
      builder: (context, profile, _) {
        if (profile == null) {
          return PressScale(
            onTap: onTap,
            child: Container(
              width: 40, height: 40,
              decoration: const BoxDecoration(
                color: SemaColors.card, shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                PhosphorIconsRegular.userPlus,
                size: 17, color: SemaColors.ink,
              ),
            ),
          );
        }
        final label = profile.displayName?.isNotEmpty == true
            ? profile.displayName!
            : 'Profile';
        return PressScale(
          onTap: onTap,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: SemaColors.card,
              borderRadius: BorderRadius.circular(SemaRadii.pill),
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  PhosphorIconsRegular.user,
                  size: 14, color: SemaColors.ink,
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 90),
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: SemaColors.ink,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OnlineDot extends StatelessWidget {
  const _OnlineDot();

  @override
  Widget build(BuildContext context) {
    final s = LocaleScope.of(context).strings;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 6, height: 6,
          decoration: const BoxDecoration(
            color: SemaColors.online, shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          s.t('chat.online'),
          style: const TextStyle(
            fontSize: 11.5,
            color: SemaColors.online,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _PlainBubble extends StatelessWidget {
  const _PlainBubble({
    required this.text,
    required this.fromMe,
    required this.time,
  });
  final String text;
  final bool fromMe;
  final String time;

  @override
  Widget build(BuildContext context) {
    final maxW = MediaQuery.of(context).size.width * 0.78;
    return Column(
      crossAxisAlignment:
          fromMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          constraints: BoxConstraints(maxWidth: maxW),
          padding: const EdgeInsets.fromLTRB(15, 11, 15, 12),
          decoration: BoxDecoration(
            color: fromMe ? SemaColors.ink : SemaColors.card,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: Radius.circular(fromMe ? 20 : 6),
              bottomRight: Radius.circular(fromMe ? 6 : 20),
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 14.5,
              height: 1.45,
              fontWeight: FontWeight.w500,
              color: fromMe ? Colors.white : SemaColors.ink,
              letterSpacing: -0.1,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            time,
            style: const TextStyle(
              fontSize: 11,
              color: SemaColors.inkSoft,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _Composer extends StatefulWidget {
  const _Composer({required this.onSend, required this.enabled});
  final ValueChanged<String> onSend;
  final bool enabled;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _controller = TextEditingController();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
  }

  void _onChanged() {
    final has = _controller.text.trim().isNotEmpty;
    if (has != _hasText) setState(() => _hasText = has);
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    if (!_hasText || !widget.enabled) return;
    final text = _controller.text;
    _controller.clear();
    widget.onSend(text);
  }

  @override
  Widget build(BuildContext context) {
    final s = LocaleScope.of(context).strings;
    final canSend = _hasText && widget.enabled;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 48,
                padding: const EdgeInsets.fromLTRB(18, 4, 8, 4),
                decoration: BoxDecoration(
                  color: SemaColors.card,
                  borderRadius: BorderRadius.circular(SemaRadii.pill),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        enabled: widget.enabled,
                        decoration: InputDecoration(
                          hintText: s.t('chat.typeMessage'),
                          border: InputBorder.none,
                          isDense: true,
                          hintStyle: const TextStyle(
                            fontSize: 14,
                            color: SemaColors.inkMuted,
                            letterSpacing: -0.1,
                          ),
                        ),
                        style: const TextStyle(
                          fontSize: 14,
                          color: SemaColors.ink,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        PhosphorIconsRegular.camera,
                        color: SemaColors.inkMid, size: 20,
                      ),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 36, height: 36,
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        PhosphorIconsRegular.paperclip,
                        color: SemaColors.inkMid, size: 20,
                      ),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 36, height: 36,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Right circle morphs: mic when the field is empty, send
            // when the user has typed something. Same circle stays put;
            // AnimatedSwitcher cross-fades the icon.
            PressScale(
              onTap: canSend ? _send : () {},
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color: canSend ? SemaColors.ink : SemaColors.inkSoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: anim,
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Icon(
                    _hasText
                        ? PhosphorIconsFill.paperPlaneRight
                        : PhosphorIconsBold.microphone,
                    key: ValueKey(_hasText),
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
