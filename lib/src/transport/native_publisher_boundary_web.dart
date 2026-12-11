import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart';

import '../webmcp_tool.dart';
import '../webmcp_tool_name.dart';
import 'native_publisher_boundary.dart';
import 'native_publisher_readiness.dart';

@JS('JSON.parse')
external JSAny? _parseJson(JSString encoded);

final String _invalidInput = jsonEncode(<String, Object?>{
  'ok': false,
  'error': <String, Object?>{
    'code': WebMcpNativeReasonCode.invalidInput.name,
    'retryable': false,
  },
});

/// Creates the browser native-publication boundary.
WebMcpNativeBoundary createPlatformWebMcpNativeBoundary() =>
    const BrowserWebMcpNativeBoundary();

extension type _ModelContext(JSObject _) implements JSObject, EventTarget {
  external JSPromise<JSAny?> registerTool(
    JSObject definition,
    JSObject options,
  );
}

final List<({EventTarget target, String eventName, EventListener callback})>
_activityBindings =
    <({EventTarget target, String eventName, EventListener callback})>[];

/// Publishes tools to Chrome's same-origin `document.modelContext` surface.
final class BrowserWebMcpNativeBoundary
    implements WebMcpNativeBoundary, NativePublisherReadiness {
  /// Creates a browser boundary.
  const BrowserWebMcpNativeBoundary();

  JSObject? get _modelContext {
    if (!document.hasProperty('modelContext'.toJS).toDart) {
      return null;
    }
    return document.getProperty<JSObject?>('modelContext'.toJS);
  }

  @override
  bool get isDetected => _modelContext != null;

  @override
  void waitForToolsUntil(Future<void> publication) {
    try {
      final JSObject? context = _modelContext;
      final JSAny? wait = context?.getProperty<JSAny?>(
        'waitForToolsUntil'.toJS,
      );
      if (wait != null && wait.isA<JSFunction>()) {
        (wait as JSFunction).callAsFunction(context, publication.toJS);
      }
    } on Object {
      // The advisory browser hook can throw without affecting publication.
    }
  }

  @override
  Future<WebMcpNativeRegistration> registerTool(
    WebMcpTool tool,
    WebMcpNativeInvocationHandler invoke,
  ) async {
    final JSObject? rawModelContext = _modelContext;
    final JSAny? registerTool = rawModelContext?.getProperty<JSAny?>(
      'registerTool'.toJS,
    );
    if (rawModelContext == null ||
        registerTool == null ||
        !registerTool.isA<JSFunction>()) {
      throw const WebMcpNativeBoundaryException(
        WebMcpNativeReasonCode.browserUnavailable,
      );
    }

    final AbortController controller = AbortController();
    final bool structuredOutput = tool.outputSchema != null;
    final JSFunction execute = ((JSAny? input, JSAny? options) {
      return _executeSafely(input, options, invoke, structuredOutput).toJS;
    }).toJS;
    final Map<String, Object?> metadata = webMcpNativeRegistrationObject(tool);
    final Object? exposedTo = metadata.remove('exposedTo');
    final Object? outputSchema = metadata.remove('outputSchema');
    final JSObject definition = metadata.jsify()! as JSObject;
    definition.setProperty('execute'.toJS, execute);
    final JSObject options =
        <String, Object?>{
              'signal': controller.signal,
              'exposedTo': ?exposedTo,
            }.jsify()!
            as JSObject;

    try {
      if (outputSchema != null) {
        definition.setProperty(
          'outputSchema'.toJS,
          _parseJson(jsonEncode(outputSchema).toJS),
        );
      }
      await _ModelContext(rawModelContext)
          .registerTool(definition, options)
          .toDart;
    } on Object {
      controller.abort();
      throw const WebMcpNativeBoundaryException(
        WebMcpNativeReasonCode.registrationFailed,
      );
    }
    return _BrowserWebMcpNativeRegistration(controller);
  }

  @override
  bool subscribeToolActivity(
    void Function(WebMcpNativeToolActivity activity) listener,
  ) {
    unsubscribeToolActivity();
    final JSObject? context = _modelContext;
    if (context == null) {
      return false;
    }

    void bind(String eventName, WebMcpNativeToolActivityKind kind) {
      final EventTarget target =
          context.isA<EventTarget>() &&
              context.hasProperty('on$eventName'.toJS).toDart
          ? context as EventTarget
          : window;
      final EventListener callback = ((Event event) {
        _reportActivity(event, kind, listener);
      }).toJS;
      target.addEventListener(eventName, callback);
      _activityBindings.add((
        target: target,
        eventName: eventName,
        callback: callback,
      ));
    }

    bind('toolactivated', WebMcpNativeToolActivityKind.started);
    bind('toolcancel', WebMcpNativeToolActivityKind.cancelled);
    return true;
  }

  @override
  void unsubscribeToolActivity() {
    for (final binding in _activityBindings) {
      binding.target.removeEventListener(binding.eventName, binding.callback);
    }
    _activityBindings.clear();
  }

  Future<JSAny?> _executeSafely(
    JSAny? input,
    JSAny? options,
    WebMcpNativeInvocationHandler invoke,
    bool structuredOutput,
  ) async {
    try {
      final Object? dartInput = input?.dartify();
      final String encoded = await invoke(
        dartInput,
        WebMcpNativeInvocationContext(
          cancelledBeforeDispatch: false,
          executionSignal: _adaptSignal(options),
        ),
      );
      // Parse the publisher's bounded JSON as data, preserving every own key.
      final JSString text = encoded.toJS;
      return structuredOutput ? _parseJson(text) : text;
    } on Object {
      final JSString text = _invalidInput.toJS;
      return structuredOutput ? _parseJson(text) : text;
    }
  }

  WebMcpExecutionSignal? _adaptSignal(JSAny? options) {
    if (options == null || !options.isA<JSObject>()) {
      return null;
    }
    final JSObject object = options as JSObject;
    if (!object.hasProperty('signal'.toJS).toDart) {
      return null;
    }
    final JSAny? signal = object.getProperty<JSAny?>('signal'.toJS);
    if (signal == null || !signal.isA<AbortSignal>()) {
      return null;
    }
    return _BrowserExecutionSignal(signal as AbortSignal);
  }
}

void _reportActivity(
  Event event,
  WebMcpNativeToolActivityKind kind,
  void Function(WebMcpNativeToolActivity activity) listener,
) {
  final JSObject raw = event as JSObject;
  if (!raw.hasProperty('toolName'.toJS).toDart) {
    return;
  }
  final JSAny? name = raw.getProperty<JSAny?>('toolName'.toJS);
  if (name == null || !name.isA<JSString>()) {
    return;
  }
  final String toolName = (name as JSString).toDart;
  if (!isValidWebMcpToolName(toolName)) {
    return;
  }
  listener(WebMcpNativeToolActivity(kind: kind, toolName: toolName));
}

final class _BrowserExecutionSignal implements WebMcpExecutionSignal {
  _BrowserExecutionSignal(this._signal);

  final AbortSignal _signal;
  final Map<void Function(), EventListener> _listeners =
      <void Function(), EventListener>{};

  @override
  bool get aborted => _signal.aborted;

  @override
  void addAbortListener(void Function() listener) {
    final EventListener wrapped = ((Event event) {
      listener();
    }).toJS;
    _listeners[listener] = wrapped;
    _signal.addEventListener('abort', wrapped);
  }

  @override
  void removeAbortListener(void Function() listener) {
    final EventListener? wrapped = _listeners.remove(listener);
    if (wrapped == null) {
      return;
    }
    _signal.removeEventListener('abort', wrapped);
  }
}

final class _BrowserWebMcpNativeRegistration
    implements WebMcpNativeRegistration {
  _BrowserWebMcpNativeRegistration(this._controller);

  AbortController? _controller;

  @override
  void abort() {
    _controller?.abort();
    _controller = null;
  }
}
