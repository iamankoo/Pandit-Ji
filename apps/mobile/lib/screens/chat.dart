import 'dart:async';

import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/detect.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../ui/claims.dart';
import '../ui/widgets.dart';

class _Turn {
  _Turn(this.question);

  final String question;
  ChatAnswer? answer;
  Object? error;

  bool get waiting => answer == null && error == null;
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, this.question});

  /// A question typed on the home screen.
  final String? question;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final _message = TextEditingController(text: widget.question);
  final _turns = <_Turn>[];
  Completer<void>? _abort;
  String? _conversation;
  bool _adult = false;

  @override
  void dispose() {
    _cancel();
    _message.dispose();
    super.dispose();
  }

  void _cancel() {
    final abort = _abort;
    if (abort != null && !abort.isCompleted) abort.complete();
  }

  Future<void> _send(_Turn turn, BirthProfile profile) async {
    final api = context.app.api;
    final abort = _abort = Completer<void>();
    setState(() {
      turn.answer = null;
      turn.error = null;
    });
    try {
      final answer = ChatAnswer.fromJson(
        await api.post('chat', {
              'message': turn.question,
              'profile_id': profile.id,
              'language': detectLanguage(turn.question),
              'conversation_id': _conversation,
              'subject_adult_confirmed': _adult ? true : null,
            }, abort: abort.future)
            as Json,
      );
      _conversation = answer.conversationId;
      if (mounted) setState(() => turn.answer = answer);
    } catch (error) {
      if (!mounted) return;
      final cancelled = error is ApiException && error.code == 'cancelled';
      setState(() => cancelled ? _turns.remove(turn) : turn.error = error);
    }
  }

  void _submit(BirthProfile profile) {
    final question = _message.text.trim();
    if (question.isEmpty || _turns.any((t) => t.waiting)) return;
    final turn = _Turn(question);
    setState(() => _turns.add(turn));
    _message.clear();
    _send(turn, profile);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final busy = _turns.any((t) => t.waiting);
    return AppPage(
      note: strings.t('chat.intro'),
      children: [
        ProfileGate(
          builder: (context, profile) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Muted(strings.t('chat.history')),
              const SizedBox(height: 8),
              for (final turn in _turns)
                Section(
                  title: strings.t('chat.you'),
                  children: [
                    SelectableText(turn.question),
                    const Divider(),
                    Text(
                      strings.t('app.name'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    if (turn.answer case final answer?) _Answer(answer),
                    if (turn.error case final error?)
                      ErrorNotice(
                        error: error,
                        onRetry: () => _send(turn, profile),
                      ),
                    if (turn.waiting) ...[
                      Semantics(
                        liveRegion: true,
                        child: Text(strings.t('chat.thinking')),
                      ),
                      const SizedBox(height: 8),
                      const LinearProgressIndicator(),
                      TextButton(
                        onPressed: _cancel,
                        child: Text(strings.t('common.cancel')),
                      ),
                    ],
                  ],
                ),
              TextField(
                controller: _message,
                minLines: 2,
                maxLines: 5,
                maxLength: 2000,
                decoration: InputDecoration(
                  labelText: strings.t('chat.message'),
                  hintText: strings.t('dash.askPlaceholder'),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(strings.t('chat.adult')),
                value: _adult,
                onChanged: (v) => setState(() => _adult = v!),
              ),
              FilledButton(
                onPressed: busy ? null : () => _submit(profile),
                child: Text(strings.t('chat.send')),
              ),
              const SizedBox(height: 8),
              Muted(strings.t('chat.voice')),
            ],
          ),
        ),
      ],
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer(this.answer);

  final ChatAnswer answer;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    if (answer.status == 'refused' ||
        answer.status == 'insufficient_evidence') {
      final key = answer.status == 'refused'
          ? 'chat.refused'
          : 'chat.insufficient';
      return Notice(
        [strings.t(key), ?answer.userMessage].join('\n'),
        tone: Tone.warn,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VerifiedClaims(answer.claims),
        if (answer.status == 'degraded')
          Notice(strings.t('chat.partial'), tone: Tone.warn),
        for (final code in answer.disclaimers)
          Muted(strings.t('disclaimer.$code')),
        Muted(strings.t('chat.verifiedMeaning')),
      ],
    );
  }
}
