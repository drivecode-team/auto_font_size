part of '../auto_size_text.dart';

// Everything the fitter reads, resolved once per build. The fitter reads
// neither the widget nor a context, so the request alone decides the size.
@immutable
class _FitRequest {
  const _FitRequest({
    required this.data,
    required this.textSpan,
    required this.style,
    required this.maxLines,
    required this.userScale,
    required this.minFontSize,
    required this.maxFontSize,
    required this.stepGranularity,
    required this.presetFontSizes,
    required this.wrapWords,
    required this.textAlign,
    required this.textDirection,
    required this.locale,
    required this.strutStyle,
  });

  final String? data;
  final TextSpan? textSpan;

  // Merged with the ambient default text style; its font size is never null.
  final TextStyle style;
  final int? maxLines;
  final double userScale;
  final double minFontSize;
  final double maxFontSize;
  final double stepGranularity;
  final List<double>? presetFontSizes;
  final bool wrapWords;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final StrutStyle? strutStyle;
}

class _TextFitter {
  // Whitespace where a line can break. `\s` alone would also match
  // non-breaking spaces, which must keep the words around them together.
  static final _wordSeparator = RegExp(r'[^\S\u00A0\u2007\u202F\uFEFF]+');

  late _FitRequest _request;

  void update(_FitRequest request) {
    _request = request;
  }

  FontSizeFit fit(BoxConstraints constraints) {
    final request = _request;
    final span = TextSpan(
      style: request.textSpan?.style ?? request.style,
      text: request.textSpan?.text ?? request.data,
      children: request.textSpan?.children,
      recognizer: request.textSpan?.recognizer,
    );

    return searchFontSize(
      styleFontSize: request.style.fontSize!,
      userScale: request.userScale,
      minFontSize: request.minFontSize,
      maxFontSize: request.maxFontSize,
      stepGranularity: request.stepGranularity,
      presetFontSizes: request.presetFontSizes,
      fits: (scale) => _textFits(span, scale, constraints),
    );
  }

  bool _textFits(TextSpan text, double scale, BoxConstraints constraints) {
    final request = _request;
    if (!request.wrapWords) {
      final words = text.toPlainText().split(_wordSeparator);

      final wordWrapTextPainter = TextPainter(
        text: TextSpan(
          style: text.style,
          text: words.join('\n'),
        ),
        textAlign: request.textAlign ?? TextAlign.left,
        textDirection: request.textDirection ?? TextDirection.ltr,
        textScaler: TextScaler.linear(scale),
        maxLines: words.length,
        locale: request.locale,
        strutStyle: request.strutStyle,
      );

      try {
        wordWrapTextPainter.layout(maxWidth: constraints.maxWidth);

        if (wordWrapTextPainter.didExceedMaxLines ||
            wordWrapTextPainter.width > constraints.maxWidth) {
          return false;
        }
      } finally {
        wordWrapTextPainter.dispose();
      }
    }

    final textPainter = TextPainter(
      text: text,
      textAlign: request.textAlign ?? TextAlign.left,
      textDirection: request.textDirection ?? TextDirection.ltr,
      textScaler: TextScaler.linear(scale),
      maxLines: request.maxLines,
      locale: request.locale,
      strutStyle: request.strutStyle,
    );

    try {
      textPainter.layout(maxWidth: constraints.maxWidth);

      return !(textPainter.didExceedMaxLines ||
          textPainter.height > constraints.maxHeight ||
          textPainter.width > constraints.maxWidth);
    } finally {
      textPainter.dispose();
    }
  }
}
