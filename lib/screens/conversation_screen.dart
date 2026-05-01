import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../data/seed.dart';
import '../theme/tokens.dart';
import '../widgets/press_scale.dart';
import '../widgets/waveform.dart';

enum _MsgKind { text, voice }

class _Msg {
  const _Msg({
    required this.fromMe,
    required this.kind,
    required this.time,
    this.text,
    this.duration,
  });
  final bool fromMe;
  final _MsgKind kind;
  final String time;
  final String? text;
  final String? duration;
}

class ConversationScreen extends StatelessWidget {
  const ConversationScreen({super.key, required this.language});
  final SemaLanguage language;

  static const _msgs = <_Msg>[
    _Msg(fromMe: true,  kind: _MsgKind.text,
        text: 'Good morning, Sema.', time: '10:15'),
    _Msg(fromMe: true,  kind: _MsgKind.text,
        text: "I've had a sore throat and a fever for the past few days.",
        time: '10:15'),
    _Msg(fromMe: false, kind: _MsgKind.text,
        text: "Hello. I'm sorry to hear that. What's your "
              "temperature? Any other symptoms — cough, runny nose, weakness?",
        time: '10:16'),
    _Msg(fromMe: true,  kind: _MsgKind.text,
        text: 'My temperature is around 38.5°C. I have a mild cough and feel '
              'a bit weak, but no runny nose.',
        time: '10:15'),
    _Msg(fromMe: false, kind: _MsgKind.text,
        text: "It's good there is no runny nose, but weakness and coughing "
              "are worth paying attention to. I'll record a voice message for you.",
        time: '10:16'),
    _Msg(fromMe: false, kind: _MsgKind.voice,
        duration: '0:24', time: '10:16'),
  ];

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
                _RoundIcon(icon: PhosphorIconsRegular.phone, onTap: () {}),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              itemCount: _msgs.length,
              physics: const BouncingScrollPhysics(),
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (_, i) => _Bubble(_msgs[i]),
            ),
          ),
          const _Composer(),
        ],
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
          color: SemaColors.card,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 17, color: SemaColors.ink),
      ),
    );
  }
}

class _OnlineDot extends StatelessWidget {
  const _OnlineDot();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 6, height: 6,
          decoration: const BoxDecoration(
            color: SemaColors.online,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        const Text(
          'Online',
          style: TextStyle(
            fontSize: 11.5,
            color: SemaColors.online,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.msg);
  final _Msg msg;

  @override
  Widget build(BuildContext context) {
    final isMe = msg.fromMe;
    final maxW = MediaQuery.of(context).size.width * 0.78;

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxW),
      padding: const EdgeInsets.fromLTRB(15, 11, 15, 12),
      decoration: BoxDecoration(
        color: isMe ? SemaColors.ink : SemaColors.card,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(20),
          topRight: const Radius.circular(20),
          bottomLeft: Radius.circular(isMe ? 20 : 6),
          bottomRight: Radius.circular(isMe ? 6 : 20),
        ),
      ),
      child: msg.kind == _MsgKind.voice
          ? _voice(isMe)
          : Text(
              msg.text!,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 14.5,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: isMe ? Colors.white : SemaColors.ink,
                letterSpacing: -0.1,
              ),
            ),
    );

    return Column(
      crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        bubble,
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            msg.time,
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

  Widget _voice(bool isMe) {
    final accent = isMe ? Colors.white : SemaColors.ink;
    final dimmed = isMe
        ? Colors.white.withValues(alpha: 0.6)
        : SemaColors.inkMid;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30, height: 30,
          decoration: BoxDecoration(
            color: isMe ? Colors.white : SemaColors.ink,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            PhosphorIconsFill.play,
            color: isMe ? SemaColors.ink : Colors.white,
            size: 12,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 110,
          child: Waveform(color: accent),
        ),
        const SizedBox(width: 8),
        Text(
          msg.duration ?? '0:00',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: dimmed,
          ),
        ),
      ],
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer();

  @override
  Widget build(BuildContext context) {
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
                    const Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Type a message …',
                          border: InputBorder.none,
                          isDense: true,
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: SemaColors.inkMuted,
                            letterSpacing: -0.1,
                          ),
                        ),
                        style: TextStyle(
                          fontSize: 14, color: SemaColors.ink,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(PhosphorIconsRegular.camera,
                          color: SemaColors.inkMid, size: 20),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 36, height: 36,
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(PhosphorIconsRegular.paperclip,
                          color: SemaColors.inkMid, size: 20),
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
            PressScale(
              onTap: () {},
              child: Container(
                width: 48, height: 48,
                decoration: const BoxDecoration(
                  color: SemaColors.ink,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(PhosphorIconsBold.microphone,
                    color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
