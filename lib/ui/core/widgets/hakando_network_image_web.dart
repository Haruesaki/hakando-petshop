import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

@JS()
extension type _HtmlDocument(JSObject _) implements JSObject {
  external _HtmlElement createElement(String tagName);
}

@JS('document')
external _HtmlDocument get _document;

@JS()
extension type _HtmlStyle(JSObject _) implements JSObject {
  external set width(String value);
  external set height(String value);
  external set display(String value);
  external set objectFit(String value);
  external set pointerEvents(String value);
  external set borderRadius(String value);
  external set opacity(String value);
}

@JS()
extension type _HtmlElement(JSObject _) implements JSObject {
  external set src(String value);
  external set alt(String value);
  external set draggable(bool value);
  external set onload(JSFunction? value);
  external set onerror(JSFunction? value);
  external _HtmlStyle get style;
}

/// Membangun gambar jaringan via elemen HTML `<img>` pada Flutter Web agar
/// tidak terblokir kebijakan CORS ketika server `/storage/` tidak mengirim header CORS.
Widget buildPlatformNetworkImage({
  required String imageUrl,
  required Widget fallbackWidget,
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  BorderRadius? borderRadius,
  String? semanticLabel,
}) {
  return _WebNetworkImage(
    imageUrl: imageUrl,
    fallbackWidget: fallbackWidget,
    width: width,
    height: height,
    fit: fit,
    borderRadius: borderRadius,
    semanticLabel: semanticLabel,
  );
}

class _WebNetworkImage extends StatefulWidget {
  const _WebNetworkImage({
    required this.imageUrl,
    required this.fallbackWidget,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.semanticLabel,
  });

  final String imageUrl;
  final Widget fallbackWidget;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final String? semanticLabel;

  @override
  State<_WebNetworkImage> createState() => _WebNetworkImageState();
}

class _WebNetworkImageState extends State<_WebNetworkImage> {
  static int _nextId = 0;

  late String _viewType;
  bool _isLoaded = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _registerView();
  }

  @override
  void didUpdateWidget(covariant _WebNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.fit != widget.fit ||
        oldWidget.borderRadius != widget.borderRadius ||
        oldWidget.semanticLabel != widget.semanticLabel) {
      _isLoaded = false;
      _hasError = false;
      _registerView();
    }
  }

  void _registerView() {
    final viewType = 'hakando-web-img-${_nextId++}';
    _viewType = viewType;

    final currentUrl = widget.imageUrl;
    final cssObjectFit = _mapObjectFit(widget.fit);
    final radiusPx = widget.borderRadius?.topLeft.x;
    final altText = widget.semanticLabel?.trim() ?? '';

    ui_web.platformViewRegistry.registerViewFactory(viewType, (int _) {
      final img = _document.createElement('img');
      img.src = currentUrl;
      img.alt = altText;
      img.draggable = false;
      img.style.width = '100%';
      img.style.height = '100%';
      img.style.display = 'block';
      img.style.objectFit = cssObjectFit;
      img.style.pointerEvents = 'none';
      img.style.opacity = '0';
      if (radiusPx != null && radiusPx > 0) {
        img.style.borderRadius = '${radiusPx}px';
      }

      img.onload = (() {
        img.style.opacity = '1';
        if (mounted && _viewType == viewType && !_isLoaded) {
          setState(() => _isLoaded = true);
        }
      }).toJS;

      img.onerror = (() {
        if (mounted && _viewType == viewType && !_hasError) {
          setState(() => _hasError = true);
        }
      }).toJS;

      return img;
    });
  }

  String _mapObjectFit(BoxFit fit) {
    switch (fit) {
      case BoxFit.cover:
        return 'cover';
      case BoxFit.contain:
        return 'contain';
      case BoxFit.fill:
        return 'fill';
      case BoxFit.none:
        return 'none';
      case BoxFit.fitWidth:
      case BoxFit.fitHeight:
      case BoxFit.scaleDown:
        return 'scale-down';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return widget.fallbackWidget;
    }

    Widget result = Stack(
      fit: (widget.width != null && widget.height != null)
          ? StackFit.expand
          : StackFit.loose,
      children: [
        Visibility(
          visible: !_isLoaded,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: widget.fallbackWidget,
        ),
        Positioned.fill(
          child: HtmlElementView(
            key: ValueKey<String>(_viewType),
            viewType: _viewType,
          ),
        ),
      ],
    );

    if (widget.width != null || widget.height != null) {
      result = SizedBox(
        width: widget.width,
        height: widget.height,
        child: result,
      );
    }

    if (widget.semanticLabel != null && widget.semanticLabel!.trim().isNotEmpty) {
      result = Semantics(
        image: true,
        label: widget.semanticLabel!.trim(),
        child: result,
      );
    }

    return result;
  }
}
