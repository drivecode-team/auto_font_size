part of '../auto_font_size.dart';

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
    required this.rendering,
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
  final _TextRendering rendering;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _FitRequest &&
          other.data == data &&
          other.textSpan == textSpan &&
          other.style == style &&
          other.maxLines == maxLines &&
          other.userScale == userScale &&
          other.minFontSize == minFontSize &&
          other.maxFontSize == maxFontSize &&
          other.stepGranularity == stepGranularity &&
          listEquals(other.presetFontSizes, presetFontSizes) &&
          other.wrapWords == wrapWords &&
          other.textAlign == textAlign &&
          other.textDirection == textDirection &&
          other.locale == locale &&
          other.strutStyle == strutStyle &&
          other.rendering == rendering;

  @override
  int get hashCode => Object.hash(
        data,
        textSpan,
        style,
        maxLines,
        userScale,
        minFontSize,
        maxFontSize,
        stepGranularity,
        presetFontSizes == null ? null : Object.hashAll(presetFontSizes!),
        wrapWords,
        textAlign,
        textDirection,
        locale,
        strutStyle,
        rendering,
      );
}

// How the built Text lays out, resolved from the ambient defaults exactly as
// Text and RichText resolve them on the oldest supported Flutter.
@immutable
class _TextRendering {
  const _TextRendering({
    required this.defaultStyle,
    required this.boldText,
    required this.textAlign,
    required this.textDirection,
    required this.locale,
    required this.softWrap,
    required this.overflow,
    required this.defaultOverflow,
    required this.textWidthBasis,
    required this.textHeightBehavior,
  });

  final TextStyle defaultStyle;
  final bool boldText;
  final TextAlign textAlign;
  final TextDirection textDirection;
  final Locale? locale;
  final bool softWrap;
  final TextOverflow? overflow;
  final TextOverflow defaultOverflow;
  final TextWidthBasis textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _TextRendering &&
          other.defaultStyle == defaultStyle &&
          other.boldText == boldText &&
          other.textAlign == textAlign &&
          other.textDirection == textDirection &&
          other.locale == locale &&
          other.softWrap == softWrap &&
          other.overflow == overflow &&
          other.defaultOverflow == defaultOverflow &&
          other.textWidthBasis == textWidthBasis &&
          other.textHeightBehavior == textHeightBehavior;

  @override
  int get hashCode => Object.hash(
        defaultStyle,
        boldText,
        textAlign,
        textDirection,
        locale,
        softWrap,
        overflow,
        defaultOverflow,
        textWidthBasis,
        textHeightBehavior,
      );
}

typedef _Probe = ({bool fitsWidthAndLines, double height});

typedef _TextMetrics = ({
  Size size,
  double minIntrinsicWidth,
  double maxIntrinsicWidth,
  double alphabeticBaseline,
});

class _TextFitter {
  // Whitespace where a line can break. `\s` alone would also match
  // non-breaking spaces, which must keep the words around them together.
  static final _wordSeparator = RegExp(r'[^\S\u00A0\u2007\u202F\uFEFF]+');

  // Every width of a resize animation is a new key, so the memos start over
  // when full instead of growing.
  static const _memoCapacity = 64;

  _FitRequest? _request;

  // A probe lays out at the constraints' maxWidth only; maxHeight is compared
  // with the stored height, so one entry answers every maxHeight.
  final _probes = <(double maxWidth, double scale), _Probe>{};
  final _renderedMetrics =
      <(double fontSize, double minWidth, double maxWidth), _TextMetrics>{};

  // Keeps the measurements when the request is equal to the previous one,
  // which is the case for most rebuilds, group notifications included.
  void update(_FitRequest request) {
    if (request != _request) {
      _request = request;
      clear();
    }
  }

  void clear() {
    _probes.clear();
    _renderedMetrics.clear();
  }

  // The size the search returns when no candidate fits, which is the
  // narrowest the text can render.
  double get smallestFontSize {
    final request = _request!;
    final presetFontSizes = request.presetFontSizes;
    if (presetFontSizes != null) {
      return presetFontSizes.last * request.userScale;
    }
    return gridSteps(request.minFontSize, request.stepGranularity).floor() *
        request.userScale *
        request.stepGranularity;
  }

  FontSizeFit fit(BoxConstraints constraints) {
    final request = _request!;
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
      fits: (scale) {
        final maxWidth = constraints.maxWidth;
        final probe = _remember(
          _probes,
          (maxWidth, scale),
          () => _probe(span, scale, maxWidth),
        );
        return probe.fitsWidthAndLines &&
            !(probe.height > constraints.maxHeight);
      },
    );
  }

  // Lays out the Text built at [fontSize] the way its RenderParagraph does
  // for the same widths, so that dry and intrinsic sizes equal the real ones.
  _TextMetrics measureRendered(
    double fontSize, {
    required double minWidth,
    required double maxWidth,
  }) {
    final request = _request!;
    final rendering = request.rendering;
    final data = request.data;
    final textSpan = request.textSpan;

    final textStyle = data != null
        ? request.style.copyWith(fontSize: fontSize)
        : request.style;
    var style =
        textStyle.inherit ? rendering.defaultStyle.merge(textStyle) : textStyle;
    if (rendering.boldText) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final overflow =
        rendering.overflow ?? style.overflow ?? rendering.defaultOverflow;
    final ellipsis = overflow == TextOverflow.ellipsis;
    final layoutMaxWidth =
        rendering.softWrap || ellipsis ? maxWidth : double.infinity;

    return _remember(_renderedMetrics, (fontSize, minWidth, layoutMaxWidth),
        () {
      final painter = TextPainter(
        text: TextSpan(
          style: style,
          text: data,
          children: textSpan == null ? null : [textSpan],
        ),
        textAlign: rendering.textAlign,
        textDirection: rendering.textDirection,
        locale: rendering.locale,
        textScaler: TextScaler.linear(
          data != null ? 1 : fontSize / request.style.fontSize!,
        ),
        maxLines: request.maxLines,
        ellipsis: ellipsis ? '\u2026' : null,
        strutStyle: request.strutStyle,
        textWidthBasis: rendering.textWidthBasis,
        textHeightBehavior: rendering.textHeightBehavior,
      );

      try {
        painter.layout(minWidth: minWidth, maxWidth: layoutMaxWidth);
        return (
          size: painter.size,
          minIntrinsicWidth: painter.minIntrinsicWidth,
          maxIntrinsicWidth: painter.maxIntrinsicWidth,
          alphabeticBaseline:
              painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        );
      } finally {
        painter.dispose();
      }
    });
  }

  // Measures as auto_size_text 3.0.0 does, not as the Text renders (left to
  // right and left aligned by default, no Bold Text), so that the fitted
  // sizes stay the same.
  _Probe _probe(TextSpan text, double scale, double maxWidth) {
    final request = _request!;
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
        wordWrapTextPainter.layout(maxWidth: maxWidth);

        if (wordWrapTextPainter.didExceedMaxLines ||
            wordWrapTextPainter.width > maxWidth) {
          return (fitsWidthAndLines: false, height: double.infinity);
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
      textPainter.layout(maxWidth: maxWidth);

      return (
        fitsWidthAndLines:
            !(textPainter.didExceedMaxLines || textPainter.width > maxWidth),
        height: textPainter.height,
      );
    } finally {
      textPainter.dispose();
    }
  }

  static V _remember<K, V extends Object>(
    Map<K, V> memo,
    K key,
    V Function() measure,
  ) {
    final remembered = memo[key];
    if (remembered != null) {
      return remembered;
    }
    final value = measure();
    if (memo.length >= _memoCapacity) {
      memo.clear();
    }
    return memo[key] = value;
  }
}

class _AutoSizeIntrinsics extends SingleChildRenderObjectWidget {
  const _AutoSizeIntrinsics({
    required this.fitter,
    required this.state,
    required super.child,
  });

  final _TextFitter fitter;
  final _AutoSizeTextState state;

  @override
  _RenderAutoSizeIntrinsics createRenderObject(BuildContext context) =>
      _RenderAutoSizeIntrinsics(fitter, state);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderAutoSizeIntrinsics renderObject,
  ) {
    // A build may change the fitter's request or the group size without
    // changing the constraints, so the intrinsic and dry sizes cached by
    // this box and its ancestors are stale.
    renderObject
      ..fitter = fitter
      ..state = state
      ..markNeedsLayout();
  }
}

// Answers the intrinsic and dry layout queries that the LayoutBuilder below
// cannot answer, with the size the next layout will give the text.
class _RenderAutoSizeIntrinsics extends RenderProxyBox
    with RelayoutWhenSystemFontsChangeMixin {
  _RenderAutoSizeIntrinsics(this.fitter, this.state);

  _TextFitter fitter;
  _AutoSizeTextState state;

  // A font loaded at runtime changes what the text measures, so nothing the
  // fitter remembers holds any more. The text must be fitted again too: the
  // LayoutBuilder below builds it again only for new constraints, so a text
  // in a fixed box would keep the size it got with the fallback font
  // (simc/auto_size_text#123).
  @override
  void systemFontsDidChange() {
    fitter.clear();
    super.systemFontsDidChange();
    state._refit();
  }

  // Queries may ask about constraints that are never laid out, so they only
  // apply the group the way the next layout will and never update it.
  double _renderedFontSize(double fontSize) =>
      state.widget.group?._fontSizeFor(state, fontSize) ?? fontSize;

  _TextMetrics _measureFitted(BoxConstraints constraints) {
    final fontSize = fitter.fit(constraints).fontSize;
    return fitter.measureRendered(
      _renderedFontSize(fontSize),
      minWidth: constraints.minWidth,
      maxWidth: constraints.maxWidth,
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) => fitter
      .measureRendered(
        _renderedFontSize(fitter.smallestFontSize),
        minWidth: 0,
        maxWidth: double.infinity,
      )
      .minIntrinsicWidth;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _measureFitted(BoxConstraints(maxHeight: height)).maxIntrinsicWidth;

  @override
  double computeMinIntrinsicHeight(double width) => _intrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _intrinsicHeight(width);

  double _intrinsicHeight(double width) {
    final fontSize = fitter.fit(BoxConstraints(maxWidth: width)).fontSize;
    return fitter
        .measureRendered(
          _renderedFontSize(fontSize),
          minWidth: width,
          maxWidth: width,
        )
        .size
        .height;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_measureFitted(constraints).size);

  // Like RenderParagraph, which reports its alphabetic baseline for both
  // baselines.
  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) =>
      _measureFitted(constraints).alphabeticBaseline;
}
