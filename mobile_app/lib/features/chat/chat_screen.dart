// Arth Saathi account data integration v1
import '../../core/services/auth_service.dart';
import '../../core/services/account_data_service.dart';
import '../../l10n/plan_copy.dart';
import '../../l10n/v2_strings.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/api_service.dart';
import '../../core/services/voice_service.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/chat_copy.dart';
import '../../l10n/batch7_copy.dart';
import 'chat_widgets.dart';
import '../../l10n/batch_copy.dart';
import '../fraud/fraud_screen.dart';
import '../documents/document_screen.dart';
import '../money/emi_screen.dart';
import '../budget/budget_screen.dart';
import '../schemes/scheme_screen.dart';
import '../money/money_screen.dart';
import '../learning/learning_screen.dart';
import '../updates/updates_screen.dart';
import '../../l10n/plus_copy.dart';
import '../../l10n/money_copy.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final String language;
  final List<ChatSource> sources;
  final DateTime? createdAt;
  final String? retryQuestion;
  final String? toolAction, toolInput;

  const ChatMessage({
    required this.text,
    required this.isUser,
    this.language = 'en-IN',
    this.sources = const [],
    this.createdAt,
    this.retryQuestion,
    this.toolAction,
    this.toolInput,
  });
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    this.currentLanguage,
    this.onLanguageChanged,
    this.onBack,
    this.onSignIn,
  });

  final String? currentLanguage;
  final Future<void> Function(String)? onLanguageChanged;
  final VoidCallback? onBack;
  final VoidCallback? onSignIn;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final controller = TextEditingController();
  final scrollController = ScrollController();
  final composerFocus = FocusNode();

  final recorder = AudioRecorder();
  final player = AudioPlayer();

  final BytesBuilder recordedAudio = BytesBuilder();

  StreamSubscription<Uint8List>? recordingSubscription;
  Completer<void>? recordingDone;
  Timer? recordingTimer;

  bool recordingFailed = false;

  bool loading = false;
  bool recording = false;
  bool voiceBusy = false;

  ChatMessage? speakingMessage;
  Completer<void>? speechCancel;

  final List<ChatMessage> messages = [];
  String? _storedSessionId;
  String? _storedOwnerId;

  AppLocalizations get l => AppLocalizations.of(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final greeting = ChatMessage(
      text: l.chatGreeting,
      isUser: false,
      language: '${Localizations.localeOf(context).languageCode}-IN',
    );
    if (messages.isEmpty) {
      messages.add(greeting);
    } else if (messages.length == 1 && speakingMessage == null) {
      // Translate the initial welcome when the user changes the app language.
      messages[0] = greeting;
    }
  }

  bool get busy => loading || recording || voiceBusy || speakingMessage != null;

  Future<void> _resumeSavedChat() async {
    final owner = AuthService.session.value?.profile.id;
    final token = AuthService.accessToken;
    if (busy || owner == null || token == null) return;
    final copy = PlanCopy.of(context);
    if (messages.length > 1 || controller.text.trim().isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(copy['resume']),
          content: Text(V2Strings.of(ctx)['leaveWarning']),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.accountCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(copy['resume']),
            ),
          ],
        ),
      );
      if (!mounted ||
          confirmed != true ||
          busy ||
          AuthService.accessToken != token)
        return;
    }
    final originalDraft = controller.text;
    setState(() => loading = true);
    try {
      final sessions = await AccountDataService.history();
      if (!mounted || AuthService.accessToken != token) return;
      if (sessions.isEmpty) {
        showMessage(l.accountNoHistory);
        return;
      }
      final selected = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(copy['resume']),
          content: SizedBox(
            width: 420,
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(copy['historyNote']),
                for (final session in sessions)
                  ListTile(
                    leading: const Icon(Icons.chat_bubble_outline),
                    title: Text(
                      DateTime.tryParse(session['created_at'].toString())
                              ?.toLocal()
                              .toString()
                              .split('.')
                              .first ??
                          l.accountConversation,
                    ),
                    onTap: () => Navigator.pop(ctx, session['id'].toString()),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.accountCancel),
            ),
          ],
        ),
      );
      if (!mounted || selected == null || AuthService.accessToken != token)
        return;
      final rows = <Map<String, dynamic>>[];
      for (var offset = 0; offset <= 300; offset += 100) {
        final page = await AccountDataService.messages(
          selected,
          offset: offset,
        );
        if (!mounted || AuthService.accessToken != token) return;
        rows.addAll(page);
        if (rows.length > 300) {
          showMessage(l.chatConnectionError);
          return;
        }
        if (page.length < 100) break;
      }
      if (rows.length < 2) {
        showMessage(l.accountNoHistory);
        return;
      }
      final restored = rows
          .where((row) => ['user', 'assistant'].contains(row['role']))
          .map(
            (row) => ChatMessage(
              text: row['content'].toString(),
              isUser: row['role'] == 'user',
              language: widget.currentLanguage ?? 'en-IN',
              createdAt: DateTime.tryParse(row['created_at'].toString())
                  ?.toLocal(),
            ),
          )
          .toList();
      if (restored.length < 2 || !restored.any((message) => message.isUser))
        return;
      if (controller.text != originalDraft) {
        showMessage(ChatCopy.of(context).existingDraft);
        return;
      }
      setState(() {
        messages
          ..clear()
          ..addAll(restored);
        controller.clear();
        _storedOwnerId = owner;
        _storedSessionId = selected;
      });
      scrollToBottom();
    } catch (_) {
      if (mounted && AuthService.accessToken == token)
        showMessage(l.chatConnectionError);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void showMessage(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> startRecording() async {
    if (busy) return;

    setState(() {
      voiceBusy = true;
    });

    try {
      final permission = await recorder.hasPermission();

      if (!mounted) return;

      if (!permission) {
        showMessage(l.microphonePermission);
        return;
      }

      recordedAudio.clear();
      recordingFailed = false;

      final done = Completer<void>();
      recordingDone = done;

      final stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );

      if (!mounted) return;

      recordingSubscription = stream.listen(
        (data) {
          // Maximum of 25 seconds of 16 kHz mono PCM.
          const maxBytes = 25 * 16000 * 2;

          final remaining = maxBytes - recordedAudio.length;

          if (remaining > 0) {
            recordedAudio.add(
              data.length <= remaining ? data : data.sublist(0, remaining),
            );
          }
        },
        onDone: () {
          if (!done.isCompleted) {
            done.complete();
          }
        },
        onError: (Object error, StackTrace stack) {
          recordingFailed = true;

          if (!done.isCompleted) {
            done.complete();
          }
        },
      );

      setState(() {
        recording = true;
      });

      recordingTimer = Timer(const Duration(seconds: 25), () {
        if (mounted && recording) {
          unawaited(stopRecording());
        }
      });
    } catch (_) {
      showMessage(l.recordingStartError);
    } finally {
      if (mounted) {
        setState(() {
          voiceBusy = false;
        });
      }
    }
  }

  Future<void> stopRecording() async {
    if (!recording || voiceBusy) return;

    recordingTimer?.cancel();

    setState(() {
      recording = false;
      voiceBusy = true;
    });

    try {
      await recorder.stop();

      await recordingDone?.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () {},
      );

      await recordingSubscription?.cancel();
      recordingSubscription = null;

      final pcm = recordedAudio.takeBytes();

      if (recordingFailed || pcm.length < 3200) {
        showMessage(l.recordingEmpty);
        return;
      }

      final wav = VoiceService.pcmToWav(pcm);

      final prefs = SharedPreferencesAsync();

      final language = await prefs.getString('preferred_language') ?? 'en-IN';

      final transcript = await VoiceService.transcribe(wav, language);

      if (!mounted) return;

      final existing = controller.text.trim();

      controller.text = existing.isEmpty ? transcript : '$existing $transcript';

      controller.selection = TextSelection.collapsed(
        offset: controller.text.length,
      );
      showMessage(Batch7Copy.of(context)['voiceReview']);
    } catch (_) {
      showMessage(l.speechRecognitionError);
    } finally {
      await recordingSubscription?.cancel();
      recordingSubscription = null;

      if (mounted) {
        setState(() {
          voiceBusy = false;
        });
      }
    }
  }

  Future<void> speakMessage(ChatMessage message) async {
    if (busy) return;

    final cancel = Completer<void>();
    speechCancel = cancel;

    setState(() {
      speakingMessage = message;
    });

    try {
      final text = message.text.replaceAll(RegExp(r'\[S\d+\]'), '');

      final chunks = VoiceService.speechChunks(text);

      for (final chunk in chunks) {
        if (!mounted || cancel.isCompleted) break;

        final audio = await Future.any<Uint8List?>([
          VoiceService.synthesize(chunk, message.language),
          cancel.future.then<Uint8List?>((_) => null),
        ]);

        if (audio == null || !mounted || cancel.isCompleted) {
          break;
        }

        final completed = Completer<void>();

        final subscription = player.onPlayerComplete.listen((_) {
          if (!completed.isCompleted) {
            completed.complete();
          }
        });

        try {
          await player.play(BytesSource(audio, mimeType: 'audio/wav'));

          await Future.any<void>([completed.future, cancel.future])
              .timeout(const Duration(minutes: 5));
        } finally {
          await subscription.cancel();
        }
      }
    } catch (_) {
      if (!cancel.isCompleted) {
        showMessage(l.speechPlaybackError);
      }
    } finally {
      if (mounted) {
        try {
          await player.stop();
        } catch (_) {}

        if (mounted) {
          setState(() {
            speakingMessage = null;
            speechCancel = null;
          });
        }
      }
    }
  }

  void stopSpeaking() {
    final cancel = speechCancel;

    if (cancel != null && !cancel.isCompleted) {
      cancel.complete();
    }
  }

  Future<void> sendMessage() async {
    final message = controller.text.trim();

    if (message.isEmpty || busy) return;

    if (message.length > 2000) {
      showMessage(l.shortenQuestion);
      return;
    }

    ChatMessage? reply;
    bool autoVoice = false;
    final token = AuthService.accessToken;
    final owner = AuthService.session.value?.profile.id;

    setState(() {
      messages.add(
        ChatMessage(
          text: message,
          isUser: true,
          createdAt: DateTime.now(),
          language: '${Localizations.localeOf(context).languageCode}-IN',
        ),
      );

      controller.clear();
      loading = true;
    });

    scrollToBottom();

    try {
      final prefs = SharedPreferencesAsync();

      final language = await prefs.getString('preferred_language') ?? 'en-IN';

      autoVoice = await prefs.getBool('voice_responses') ?? false;

      final result = await ApiService.sendMessage(
        message,
        language,
        accessToken: token,
        sessionId: token != null && owner == _storedOwnerId
            ? _storedSessionId
            : null,
      );
      if (!mounted) return;
      if (result.historyStatus == 'saved' &&
          owner != null &&
          owner == AuthService.session.value?.profile.id) {
        _storedOwnerId = owner;
        _storedSessionId = result.sessionId;
      } else {
        _storedOwnerId = null;
        _storedSessionId = null;
      }
      if (result.historyStatus == 'unavailable') {
        showMessage(l.accountHistoryNotSaved);
      }

      reply = ChatMessage(
        text: result.answer,
        isUser: false,
        language: language,
        sources: result.sources,
        toolAction: result.toolAction,
        toolInput: result.toolInput,
        createdAt: DateTime.now(),
      );

      setState(() {
        messages.add(reply!);
      });
    } catch (error) {
      if (error is ChatAuthenticationException &&
          AuthService.session.value?.accessToken == token) {
        AuthService.signOut();
        if (mounted) showMessage(l.accountSessionExpired);
      }
      if (!mounted) return;

      final copy7 = Batch7Copy.of(context);
      final errorText = switch (error) {
        ChatAuthenticationException() => l.accountSessionExpired,
        ChatApiException(statusCode: 429) => copy7['rate'],
        ChatApiException(statusCode: 503) => copy7['unavailable'],
        ChatApiException(statusCode: 422) => copy7['invalid'],
        ChatApiException() => copy7['server'],
        TimeoutException() => copy7['timeout'],
        _ => l.chatConnectionError,
      };
      setState(() {
        messages.add(
          ChatMessage(
            text: errorText,
            language: '${Localizations.localeOf(context).languageCode}-IN',
            isUser: false,
            createdAt: DateTime.now(),
            retryQuestion: message,
          ),
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });

        scrollToBottom();
      }
    }

    if (mounted && autoVoice && reply != null) {
      unawaited(speakMessage(reply));
    }
  }

  Future<void> openSource(ChatSource source) async {
    final uri = Uri.tryParse(source.url);

    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        uri.port != 443 ||
        !(uri.host == 'rbi.org.in' ||
            uri.host.endsWith('.rbi.org.in') ||
            const {
              'dicgc.org.in',
              'www.dicgc.org.in',
              'investor.sebi.gov.in',
              'www.npci.org.in',
              'npci.org.in',
              'www.pmkisan.gov.in',
              'pmkisan.gov.in',
              'pmjdy.gov.in',
              'www.pmjdy.gov.in',
              'www.labour.gov.in',
              'labour.gov.in',
              'financialservices.gov.in',
              'www.financialservices.gov.in',
              'bimabharosa.irdai.gov.in',
              'cybercrime.gov.in',
              'www.cybercrime.gov.in',
            }.contains(uri.host))) {
      showMessage(l.sourceOpenError);
      return;
    }

    try {
      final opened = await launchUrl(
        source.page > 0 ? uri.replace(fragment: 'page=${source.page}') : uri,
        webOnlyWindowName: '_blank',
      );

      if (!opened) {
        showMessage(l.sourceOpenError);
      }
    } catch (_) {
      showMessage(l.sourceOpenError);
    }
  }

  void _usePrompt(String question) {
    if (busy) return;
    if (controller.text.trim().isNotEmpty &&
        controller.text.trim() != question) {
      showMessage(ChatCopy.of(context).existingDraft);
      return;
    }
    controller.text = question;
    controller.selection = TextSelection.collapsed(offset: question.length);
    composerFocus.requestFocus();
  }

  List<String> _suggestions(ChatCopy copy) {
    if (loading) return const [];
    if (messages.length == 1) return copy.starters;
    if (messages.last.isUser ||
        messages.last.retryQuestion != null ||
        messages.last.toolAction != null) {
      return const [];
    }
    final question = messages.lastWhere((message) => message.isUser).text;
    if (question.length > 180) return const [];
    return [copy.simple(question), copy.example(question)];
  }

  void _openTool(ChatMessage message) {
    if (busy) return;
    final screen = switch (message.toolAction) {
      'fraud' => FraudScreen(initialMessage: message.toolInput),
      'document' => const DocumentScreen(),
      'emi' => const EmiScreen(),
      'budget' => const BudgetScreen(),
      'schemes' => const SchemeScreen(),
      'money' => MoneyScreen(
        onSignIn:
            widget.onSignIn ??
            () => showMessage(MoneyCopy.of(context)['guest']),
      ),
      'learning' => const LearningScreen(),
      'updates' => const UpdatesScreen(),
      _ => null,
    };
    if (screen != null) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    }
  }

  Widget buildMessage(ChatMessage message) {
    final isSpeaking = identical(speakingMessage, message);
    return SaathiChatBubble(
      text: message.text,
      isUser: message.isUser,
      createdAt: message.createdAt,
      sources: message.sources,
      isError: message.retryQuestion != null,
      isSpeaking: isSpeaking,
      listenEnabled: isSpeaking || !busy,
      onListen: message.isUser || message.retryQuestion != null
          ? null
          : isSpeaking
          ? stopSpeaking
          : () => speakMessage(message),
      onOpenSource: openSource,
      toolLabel: switch (message.toolAction) {
        null => null,
        'money' => MoneyCopy.of(context)['title'],
        'learning' => l.dailyLearning,
        'updates' => PlusCopy.of(context)['updates'],
        final action => BatchCopy.of(context)[action],
      },
      onTool: message.toolAction != null && !busy
          ? () => _openTool(message)
          : null,
      onRetry: message.retryQuestion != null && !busy
          ? () => _usePrompt(message.retryQuestion!)
          : null,
    );
  }

  @override
  void dispose() {
    recordingTimer?.cancel();

    stopSpeaking();

    unawaited(recordingSubscription?.cancel());
    unawaited(recorder.dispose());
    unawaited(player.dispose());

    composerFocus.dispose();
    controller.dispose();
    scrollController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final copy = ChatCopy.of(context);
    final questions = _suggestions(copy);
    final language =
        widget.currentLanguage ??
        '${Localizations.localeOf(context).languageCode}-IN';
    return Scaffold(
      appBar: AppBar(
        leading: widget.onBack == null
            ? null
            : BackButton(onPressed: widget.onBack),
        title: Text(copy.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (AuthService.accessToken != null)
            IconButton(
              tooltip: PlanCopy.of(context)['resume'],
              onPressed: busy ? null : _resumeSavedChat,
              icon: const Icon(Icons.history),
            ),
          if (widget.onLanguageChanged != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: PopupMenuButton<String>(
                enabled: !busy,
                tooltip: ChatCopy.languages[language] ?? 'English',
                initialValue: language,
                onSelected: (value) async {
                  try {
                    await widget.onLanguageChanged!(value);
                  } catch (_) {
                    if (mounted) showMessage(l.saveLanguageError);
                  }
                },
                itemBuilder: (_) => [
                  for (final entry in ChatCopy.languages.entries)
                    PopupMenuItem(value: entry.key, child: Text(entry.value)),
                ],
                child: Container(
                  constraints: const BoxConstraints(
                    maxWidth: 124,
                    minHeight: 44,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: c.outline),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          ChatCopy.languages[language] ?? 'English',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.expand_more, size: 19),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  itemCount: messages.length + (questions.isEmpty ? 0 : 1),
                  itemBuilder: (context, index) {
                    if (index < messages.length) {
                      return buildMessage(messages[index]);
                    }
                    return SaathiSuggestionList(
                      label: messages.length == 1
                          ? copy.suggested
                          : copy.followUp,
                      questions: questions,
                      onSelect: _usePrompt,
                      enabled: !busy,
                    );
                  },
                ),
              ),
              if (recording || loading || voiceBusy)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SaathiChatStatus(
                    text: recording
                        ? l.recordingStatus
                        : voiceBusy
                        ? l.processingVoice
                        : copy.thinking,
                    recording: recording,
                  ),
                ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Material(
                        color: c.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                          side: BorderSide(color: c.outline),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: controller,
                                  focusNode: composerFocus,
                                  enabled: !recording && !voiceBusy,
                                  minLines: 1,
                                  maxLines: 3,
                                  textInputAction: TextInputAction.send,
                                  onSubmitted: (_) => sendMessage(),
                                  decoration: InputDecoration(
                                    hintText: copy.placeholder,
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    disabledBorder: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 13,
                                    ),
                                  ),
                                ),
                              ),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: controller,
                                builder: (context, value, child) {
                                  if (value.text.trim().isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return IconButton(
                                    tooltip: l.sendMessage,
                                    onPressed: busy ? null : sendMessage,
                                    icon: const Icon(Icons.send_rounded),
                                    color: c.primary,
                                  );
                                },
                              ),
                              IconButton(
                                tooltip: recording
                                    ? l.stopRecording
                                    : l.recordQuestion,
                                onPressed: recording
                                    ? stopRecording
                                    : busy
                                    ? null
                                    : startRecording,
                                style: IconButton.styleFrom(
                                  backgroundColor: recording
                                      ? c.error
                                      : c.primary,
                                  foregroundColor: recording
                                      ? c.onError
                                      : c.onPrimary,
                                  disabledBackgroundColor:
                                      c.surfaceContainerHighest,
                                  disabledForegroundColor: c.onSurfaceVariant,
                                  minimumSize: const Size(48, 48),
                                ),
                                icon: Icon(
                                  recording
                                      ? Icons.stop_circle_outlined
                                      : Icons.mic_none_rounded,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l.recordingPrivacy,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: c.onSurfaceVariant),
                      ),
                    ],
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
