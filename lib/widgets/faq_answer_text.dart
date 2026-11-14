import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class FaqAnswerSegment {
  const FaqAnswerSegment({required this.text, this.url});

  final String text;
  final String? url;
}

class FaqAnswerText extends StatefulWidget {
  const FaqAnswerText({
    super.key,
    required this.text,
    this.style,
    this.textAlign = TextAlign.start,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;

  static final _linkPattern = RegExp(
    r'\[([^\]]+)\]\(([^)\s]+)\)|((?:https?://|mailto:|tel:)[^\s<>]+)',
    caseSensitive: false,
  );

  static List<FaqAnswerSegment> parseSegments(String text) {
    final segments = <FaqAnswerSegment>[];
    var cursor = 0;
    for (final match in _linkPattern.allMatches(text)) {
      if (match.start > cursor) {
        segments.add(
          FaqAnswerSegment(text: text.substring(cursor, match.start)),
        );
      }

      final isMarkdown = match.group(1) != null;
      var url = match.group(2) ?? match.group(3)!;
      var trailing = '';
      if (!isMarkdown) {
        while (url.isNotEmpty && '.,;!?'.contains(url[url.length - 1])) {
          trailing = '${url[url.length - 1]}$trailing';
          url = url.substring(0, url.length - 1);
        }
      }
      final uri = Uri.tryParse(url);
      if (uri != null && _isAllowedUri(uri)) {
        segments.add(
          FaqAnswerSegment(text: match.group(1) ?? url, url: uri.toString()),
        );
      } else {
        segments.add(FaqAnswerSegment(text: match.group(0)!));
      }
      if (trailing.isNotEmpty) segments.add(FaqAnswerSegment(text: trailing));
      cursor = match.end;
    }
    if (cursor < text.length) {
      segments.add(FaqAnswerSegment(text: text.substring(cursor)));
    }
    return segments;
  }

  static bool _isAllowedUri(Uri uri) {
    if (uri.userInfo.isNotEmpty) return false;
    return switch (uri.scheme.toLowerCase()) {
      'http' || 'https' => uri.host.isNotEmpty,
      'mailto' || 'tel' => uri.path.isNotEmpty,
      _ => false,
    };
  }

  @override
  State<FaqAnswerText> createState() => _FaqAnswerTextState();
}

class _FaqAnswerTextState extends State<FaqAnswerText> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !FaqAnswerText._isAllowedUri(uri)) return;
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      opened = false;
    } on MissingPluginException {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir este link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final theme = Theme.of(context);
    final baseStyle =
        widget.style ?? theme.textTheme.bodyMedium?.copyWith(height: 1.5);
    final links = baseStyle?.copyWith(
      color: theme.colorScheme.primary,
      decoration: TextDecoration.underline,
    );
    final spans = FaqAnswerText.parseSegments(widget.text).map((segment) {
      if (segment.url == null) return TextSpan(text: segment.text);
      final recognizer = TapGestureRecognizer()
        ..onTap = () => _open(segment.url!);
      _recognizers.add(recognizer);
      return TextSpan(
        text: segment.text,
        style: links,
        recognizer: recognizer,
        mouseCursor: SystemMouseCursors.click,
      );
    }).toList();

    return SelectableText.rich(
      TextSpan(style: baseStyle, children: spans),
      textAlign: widget.textAlign,
      textScaler: MediaQuery.textScalerOf(context),
    );
  }
}
