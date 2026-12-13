import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import 'theme.dart';

/// A scrolling page: width-limited on tablets, safe around notches and the keyboard. Everything is
/// built at once so form fields keep their values while off screen.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.children, this.title, this.note});

  final List<Widget> children;

  /// Set for a pushed screen; the tab screens take their title from the shell.
  final String? title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final body = SafeArea(
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (note != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Muted(note!),
                  ),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
    if (title == null) return body;
    return Scaffold(
      appBar: AppBar(title: Text(title!)),
      body: body,
    );
  }
}

class Section extends StatelessWidget {
  const Section({super.key, this.title, required this.children, this.trailing});

  final String? title;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title!,
                          style: Theme.of(
                            context,
                          ).textTheme.titleMedium?.merge(Brand.serif),
                        ),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
              ),
            ...children,
          ],
        ),
      ),
    );
  }
}

class Muted extends StatelessWidget {
  const Muted(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
  );
}

/// Label and value rows. The value wraps, so long Hindi text and large fonts still fit.
class Facts extends StatelessWidget {
  const Facts(this.items, {super.key});

  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (label, value) in items)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Muted(label)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

enum Tone { info, warn, error }

class Notice extends StatelessWidget {
  const Notice(this.text, {super.key, this.tone = Tone.info});

  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (tone) {
      Tone.info => scheme.primary,
      Tone.warn => scheme.secondary,
      Tone.error => scheme.error,
    };
    return Semantics(
      liveRegion: tone != Tone.info,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          border: Border(left: BorderSide(color: color, width: 4)),
        ),
        child: Text(text),
      ),
    );
  }
}

class Loading extends StatelessWidget {
  const Loading({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: CircularProgressIndicator(
        semanticsLabel: context.strings.t('common.loading'),
      ),
    ),
  );
}

class ErrorNotice extends StatelessWidget {
  const ErrorNotice({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final failure = error;
    final requestId = failure is ApiException ? failure.requestId : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Notice(
          [
            strings.t(errorKey(failure)),
            if (requestId != null)
              strings.t('error.reference', {'id': requestId}),
          ].join('\n'),
          tone: Tone.error,
        ),
        if (onRetry != null)
          OutlinedButton(
            onPressed: onRetry,
            child: Text(strings.t('common.retry')),
          ),
      ],
    );
  }
}

class Empty extends StatelessWidget {
  const Empty(this.text, {super.key, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      children: [
        Text(text, textAlign: TextAlign.center),
        if (action != null)
          Padding(padding: const EdgeInsets.only(top: 12), child: action),
      ],
    ),
  );
}

/// One backend call with loading, error and retry. It runs again when `request` changes, and a
/// response that arrives for an earlier request is ignored.
class Load<T extends Object> extends StatefulWidget {
  const Load({
    super.key,
    required this.request,
    required this.fetch,
    required this.builder,
    this.placeholder,
  });

  /// Kept below the spinner or the error, for content that does not depend on the answer.
  final Widget? placeholder;

  final String request;
  final Future<T> Function() fetch;
  final Widget Function(BuildContext context, T data) builder;

  @override
  State<Load<T>> createState() => _LoadState<T>();
}

class _LoadState<T extends Object> extends State<Load<T>> {
  T? _data;
  Object? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void didUpdateWidget(Load<T> old) {
    super.didUpdateWidget(old);
    if (old.request != widget.request) _run();
  }

  Future<void> _run() async {
    final generation = ++_generation;
    setState(() {
      _data = null;
      _error = null;
    });
    try {
      final data = await widget.fetch();
      if (mounted && generation == _generation) setState(() => _data = data);
    } catch (error) {
      if (mounted && generation == _generation) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final data = _data;
    if (error == null && data != null) return widget.builder(context, data);
    final state = error == null
        ? const Loading()
        : ErrorNotice(error: error, onRetry: _run);
    final placeholder = widget.placeholder;
    if (placeholder == null) return state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [state, placeholder],
    );
  }
}

class ProfilePicker extends StatelessWidget {
  const ProfilePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.app;
    if (state.profiles.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        key: ValueKey(state.profile!.id),
        initialValue: state.profile!.id,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: context.strings.t('profile.choose'),
        ),
        items: [
          for (final p in state.profiles)
            DropdownMenuItem(value: p.id, child: Text(p.label)),
        ],
        onChanged: (id) => state.select(id!),
      ),
    );
  }
}

/// Screens that need a chart: asks for a profile first, and never calculates without a time.
class ProfileGate extends StatelessWidget {
  const ProfileGate({super.key, required this.builder, this.needsTime = true});

  final bool needsTime;
  final Widget Function(BuildContext context, BirthProfile profile) builder;

  @override
  Widget build(BuildContext context) {
    final profile = context.app.profile;
    if (profile == null) return Empty(context.strings.t('profile.none'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProfilePicker(),
        if (needsTime && profile.birthTime == null)
          Notice(context.strings.t('error.birthTimeRequired'), tone: Tone.warn)
        else
          KeyedSubtree(
            key: ValueKey('${profile.id}:${profile.version}'),
            child: builder(context, profile),
          ),
      ],
    );
  }
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.online, required this.child});

  final Stream<bool>? online;
  final Widget child;

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
    stream: online,
    initialData: true,
    builder: (context, snapshot) => Column(
      children: [
        if (snapshot.data == false)
          Material(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    context.strings.t('state.offline'),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        Expanded(child: child),
      ],
    ),
  );
}

class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return DropdownButtonFormField<AppLocale>(
      key: ValueKey(strings.locale),
      initialValue: strings.locale,
      isExpanded: true,
      decoration: InputDecoration(labelText: strings.t('lang.label')),
      items: [
        for (final locale in AppLocale.values)
          DropdownMenuItem(value: locale, child: Text(locale.label)),
      ],
      onChanged: (locale) => context.app.setLocale(locale!),
    );
  }
}
