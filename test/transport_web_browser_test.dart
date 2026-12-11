@TestOn('browser')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart';
import 'package:webmcp_flutter/src/transport/native_publisher_boundary_web.dart';
import 'package:webmcp_flutter/src/transport/transport_web.dart';
import 'package:webmcp_flutter/webmcp_flutter.dart';

const String _propertyName = 'modelContext';

@JS('Object.getOwnPropertyDescriptor')
external JSObject? _getOwnPropertyDescriptor(JSObject object, String property);

@JS('Object.defineProperty')
external void _defineProperty(
  JSObject object,
  String property,
  JSObject descriptor,
);

@JS('JSON.stringify')
external JSString _stringify(JSAny? value);

void _installModelContext(JSObject context) {
  _defineProperty(
    document,
    _propertyName,
    <String, JSAny?>{
          'value': context,
          'configurable': true.toJS,
          'writable': true.toJS,
        }.jsify()!
        as JSObject,
  );
}

void _dispatchActivity(EventTarget target, String eventName, JSAny? toolName) {
  final Event event = Event(eventName);
  event.setProperty('toolName'.toJS, toolName);
  target.dispatchEvent(event);
}

void main() {
  late JSObject? originalDescriptor;

  setUp(() {
    originalDescriptor = _getOwnPropertyDescriptor(document, _propertyName);
    expect(
      document.delete(_propertyName.toJS).toDart,
      isTrue,
      reason: 'The browser fixture must allow modelContext to be controlled.',
    );
    expect(
      document.hasProperty(_propertyName.toJS).toDart,
      isFalse,
      reason: 'Run Chrome with the experimental WebMCP feature disabled.',
    );
  });

  tearDown(() {
    final JSObject? descriptor = originalDescriptor;
    if (descriptor == null) {
      expect(document.delete(_propertyName.toJS).toDart, isTrue);
    } else {
      _defineProperty(document, _propertyName, descriptor);
    }
  });

  test('reports modelContext absent when the marker is missing', () {
    final List<String> logs = <String>[];
    final WebDetectionTransport transport = WebDetectionTransport(
      logger: logs.add,
    );

    expect(transport.id, 'web-detection');
    expect(transport.isAvailable, isFalse);
    expect(document.hasProperty(_propertyName.toJS).toDart, isFalse);
    expect(logs, <String>['modelContext detected: false; tools not published']);
  });

  test('reports modelContext present without publishing registry changes', () {
    final JSObject marker = <String, JSAny?>{}.jsify()! as JSObject;
    _installModelContext(marker);

    final List<String> logs = <String>[];
    final WebDetectionTransport transport = WebDetectionTransport(
      logger: logs.add,
    );
    expect(transport.isAvailable, isTrue);

    transport.onToolRegistered(
      WebMcpTool(
        name: 'browser_fixture',
        description: 'Controlled browser fixture',
        handler: (Map<String, Object?> arguments) => null,
      ),
    );
    transport.onToolUnregistered('browser_fixture');

    expect(document.getProperty<JSObject>(_propertyName.toJS), same(marker));
    expect(marker.hasProperty('browser_fixture'.toJS).toDart, isFalse);
    expect(logs, <String>[
      'modelContext detected: true; tools not published',
      'registered browser_fixture; tools not published',
      'unregistered browser_fixture; tools not published',
    ]);
  });

  test(
    'native readiness calls the context with a publication promise',
    () async {
      final JSObject context = JSObject();
      final Completer<JSAny?> registrationGate = Completer<JSAny?>();
      final List<String> events = <String>[];
      final List<JSObject> receivers = <JSObject>[];
      final List<JSAny?> promises = <JSAny?>[];
      AbortSignal? lifetimeSignal;
      context.setProperty(
        'waitForToolsUntil'.toJS,
        ((JSObject receiver, JSAny? promise) {
          receivers.add(receiver);
          promises.add(promise);
          events.add('readiness');
        }).toJSCaptureThis,
      );
      context.setProperty(
        'registerTool'.toJS,
        ((JSObject definition, JSObject options) {
          lifetimeSignal = options.getProperty<AbortSignal>('signal'.toJS);
          events.add('registration');
          return registrationGate.future.toJS;
        }).toJS,
      );
      _installModelContext(context);

      final WebMcp registry = WebMcp.instance;
      final WebMcpNativePublisher publisher = WebMcpNativePublisher();
      addTearDown(() async {
        if (!registrationGate.isCompleted) {
          registrationGate.complete(null);
        }
        await publisher.detach();
        registry.reset();
      });
      registry.registerTool(
        WebMcpTool(
          name: 'native.readiness',
          description: 'Native readiness fixture',
          handler: (_) => null,
        ),
      );
      final Future<WebMcpNativePublisherStatus> attach = publisher.attach();
      expect(events, <String>['readiness']);
      expect(receivers.single, same(context));
      expect(promises.single.isA<JSPromise<JSAny?>>(), isTrue);
      final Future<JSAny?> startup =
          (promises.single! as JSPromise<JSAny?>).toDart;
      var startupSettled = false;
      unawaited(startup.then<void>((_) => startupSettled = true));
      await Future<void>.delayed(Duration.zero);
      expect(events, <String>['readiness', 'registration']);
      expect(startupSettled, isFalse);

      registrationGate.complete(null);
      expect((await attach).publishedToolCount, 1);
      await startup;
      expect(startupSettled, isTrue);
      expect(lifetimeSignal!.aborted, isFalse);

      expect(registry.unregisterTool('native.readiness'), isTrue);
      expect(events.last, 'readiness');
      expect(receivers.last, same(context));
      expect(promises, hasLength(2));
      expect(promises.last.isA<JSPromise<JSAny?>>(), isTrue);
      expect(lifetimeSignal!.aborted, isFalse);
      await (promises.last! as JSPromise<JSAny?>).toDart;
      expect(lifetimeSignal!.aborted, isTrue);
    },
  );

  for (final String mode in <String>['absent', 'noncallable', 'throwing']) {
    test('native readiness $mode allows publication and cleanup', () async {
      final JSObject context = JSObject();
      final JSString wait = 'waitForToolsUntil'.toJS;
      var attempts = 0;
      switch (mode) {
        case 'noncallable':
          context.setProperty(wait, JSObject());
        case 'throwing':
          void failReadiness() {
            attempts++;
            throw StateError('Readiness unavailable');
          }

          context.setProperty(wait, failReadiness.toJS);
      }
      AbortSignal? lifetimeSignal;
      context.setProperty(
        'registerTool'.toJS,
        ((JSObject definition, JSObject options) {
          lifetimeSignal = options.getProperty<AbortSignal>('signal'.toJS);
          return Future<JSAny?>.value(null).toJS;
        }).toJS,
      );
      _installModelContext(context);

      final WebMcp registry = WebMcp.instance;
      final WebMcpNativePublisher publisher = WebMcpNativePublisher();
      addTearDown(registry.reset);
      addTearDown(publisher.detach);
      registry.registerTool(
        WebMcpTool(
          name: 'native.readiness_fallback',
          description: 'Native readiness fallback fixture',
          handler: (_) => 'local result',
        ),
      );
      expect((await publisher.attach()).publishedToolCount, 1);
      expect(lifetimeSignal!.aborted, isFalse);
      expect(
        await registry.invokeTool(
          'native.readiness_fallback',
          <String, Object?>{},
        ),
        'local result',
      );

      expect(registry.unregisterTool('native.readiness_fallback'), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(attempts, mode == 'throwing' ? 2 : 0);
      expect(publisher.status.publishedToolCount, 0);
      expect(lifetimeSignal!.aborted, isTrue);
    });
  }

  test('native registration and execution use independent signals', () async {
    JSObject? capturedDefinition;
    JSObject? capturedOptions;
    final JSFunction registerTool = ((JSObject definition, JSObject options) {
      capturedDefinition = definition;
      capturedOptions = options;
      return Future<JSAny?>.value(null).toJS;
    }).toJS;
    final JSObject marker = <String, JSAny?>{}.jsify()! as JSObject;
    marker.setProperty('registerTool'.toJS, registerTool);
    marker.setProperty('ontoolcancel'.toJS, null);
    _installModelContext(marker);
    const BrowserWebMcpNativeBoundary boundary = BrowserWebMcpNativeBoundary();
    addTearDown(boundary.unsubscribeToolActivity);
    final List<WebMcpNativeToolActivity> activities =
        <WebMcpNativeToolActivity>[];
    expect(boundary.subscribeToolActivity(activities.add), isTrue);

    final Completer<String> result = Completer<String>();
    WebMcpExecutionSignal? executionSignal;
    final WebMcpNativeRegistration registration = await boundary.registerTool(
      WebMcpTool(
        name: 'native.fixture',
        description: 'Native fixture',
        inputSchema: const <String, Object?>{'type': 'object'},
        annotations: const WebMcpToolAnnotations(
          readOnlyHint: true,
          untrustedContentHint: true,
          consequentialHint: true,
        ),
        handler: (Map<String, Object?> arguments) => null,
      ),
      (Object? input, WebMcpNativeInvocationContext context) {
        executionSignal = context.executionSignal;
        return result.future;
      },
    );
    addTearDown(registration.abort);

    final JSObject definition = capturedDefinition!;
    expect(
      definition.getProperty<JSString>('name'.toJS).toDart,
      'native.fixture',
    );
    expect(
      definition.getProperty<JSString>('description'.toJS).toDart,
      'Native fixture',
    );
    expect(definition.getProperty<JSAny?>('inputSchema'.toJS), isNotNull);
    final JSObject annotations = definition.getProperty<JSObject>(
      'annotations'.toJS,
    );
    expect(
      annotations.getProperty<JSBoolean>('readOnlyHint'.toJS).toDart,
      isTrue,
    );
    expect(
      annotations.getProperty<JSBoolean>('untrustedContentHint'.toJS).toDart,
      isTrue,
    );
    expect(
      annotations.getProperty<JSBoolean>('consequentialHint'.toJS).toDart,
      isTrue,
    );
    final JSFunction execute = definition.getProperty<JSFunction>(
      'execute'.toJS,
    );
    final AbortSignal lifetimeSignal = capturedOptions!
        .getProperty<AbortSignal>('signal'.toJS);
    final AbortController execution = AbortController();
    final JSPromise<JSAny?> invocation =
        execute.callAsFunction(
              null,
              <String, JSAny?>{'value': 1.toJS}.jsify(),
              <String, JSAny?>{'signal': execution.signal}.jsify(),
            )!
            as JSPromise<JSAny?>;
    expect(executionSignal!.aborted, isFalse);
    _dispatchActivity(window, 'toolcancel', 'native.fixture'.toJS);
    expect(activities.single.kind, WebMcpNativeToolActivityKind.cancelled);
    expect(activities.single.toolName, 'native.fixture');
    expect(executionSignal!.aborted, isFalse);
    expect(lifetimeSignal.aborted, isFalse);

    execution.abort();
    expect(executionSignal!.aborted, isTrue);
    expect(lifetimeSignal.aborted, isFalse);
    result.complete('{}');
    expect(((await invocation.toDart)! as JSString).toDart, '{}');
    registration.abort();
    expect(lifetimeSignal.aborted, isTrue);
  });

  test(
    'native origin options preserve omission, empty and populated lists',
    () async {
      JSObject? capturedDefinition;
      JSObject? capturedOptions;
      final JSObject marker = JSObject();
      marker.setProperty(
        'registerTool'.toJS,
        ((JSObject definition, JSObject options) {
          capturedDefinition = definition;
          capturedOptions = options;
          return Future<JSAny?>.value(null).toJS;
        }).toJS,
      );
      _installModelContext(marker);
      const BrowserWebMcpNativeBoundary boundary =
          BrowserWebMcpNativeBoundary();
      const List<List<String>?> exposures = <List<String>?>[
        null,
        <String>[],
        <String>['https://first.example', 'https://second.example'],
      ];
      for (final List<String>? exposedTo in exposures) {
        final WebMcpTool tool = WebMcpTool(
          name: 'native.exposure',
          description: 'Native exposure fixture',
          exposedTo: exposedTo,
          handler: (Map<String, Object?> arguments) => null,
        );
        final WebMcpNativeRegistration registration = await boundary
            .registerTool(
              tool,
              (Object? input, WebMcpNativeInvocationContext context) async =>
                  '{}',
            );
        addTearDown(registration.abort);

        final Map<String, Object?> flatMetadata =
            webMcpNativeRegistrationObject(tool);
        expect(flatMetadata.containsKey('exposedTo'), exposedTo != null);
        expect(flatMetadata['exposedTo'], exposedTo);
        expect(
          capturedDefinition!.hasProperty('exposedTo'.toJS).toDart,
          isFalse,
        );
        final JSObject options = capturedOptions!;
        expect(options.hasProperty('exposedTo'.toJS).toDart, exposedTo != null);
        expect(
          options.getProperty<JSAny?>('exposedTo'.toJS)?.dartify(),
          exposedTo,
        );
        final AbortSignal signal = options.getProperty<AbortSignal>(
          'signal'.toJS,
        );
        expect(signal.aborted, isFalse);
        registration.abort();
        expect(signal.aborted, isTrue);
      }
    },
  );

  const List<({bool activate, bool cancel})> capabilities =
      <({bool activate, bool cancel})>[
        (activate: true, cancel: true),
        (activate: false, cancel: false),
        (activate: true, cancel: false),
        (activate: false, cancel: true),
      ];

  test(
    'native output schema preserves omission, empty and authored maps',
    () async {
      JSObject? capturedDefinition;
      final JSObject context = JSObject();
      context.setProperty(
        'registerTool'.toJS,
        ((JSObject definition, JSObject options) {
          capturedDefinition = definition;
          return Future<JSAny?>.value(null).toJS;
        }).toJS,
      );
      _installModelContext(context);
      const BrowserWebMcpNativeBoundary boundary =
          BrowserWebMcpNativeBoundary();
      const List<Map<String, Object?>?> schemas = <Map<String, Object?>?>[
        null,
        <String, Object?>{},
        <String, Object?>{
          'type': 'object',
          'properties': <String, Object?>{
            '__proto__': <String, Object?>{'type': 'array'},
          },
          'required': <String>['__proto__'],
        },
      ];
      for (final Map<String, Object?>? schema in schemas) {
        final WebMcpTool tool = WebMcpTool(
          name: 'native.schema',
          description: 'Native schema fixture',
          outputSchema: schema,
          handler: (Map<String, Object?> arguments) => null,
        );
        final WebMcpNativeRegistration registration = await boundary
            .registerTool(
              tool,
              (Object? input, WebMcpNativeInvocationContext context) async =>
                  'null',
            );
        addTearDown(registration.abort);

        final JSString property = 'outputSchema'.toJS;
        expect(
          capturedDefinition!.hasProperty(property).toDart,
          schema != null,
        );
        if (schema != null) {
          final JSAny? output = capturedDefinition!.getProperty<JSAny?>(
            property,
          );
          expect(output.isA<JSObject>(), isTrue);
          expect(jsonDecode(_stringify(output).toDart), schema);
        }
        registration.abort();
      }

      await expectLater(
        boundary.registerTool(
          WebMcpTool(
            name: 'native.invalid_schema',
            description: 'Invalid native schema fixture',
            outputSchema: <String, Object?>{'type': Object()},
            handler: (Map<String, Object?> arguments) => null,
          ),
          (Object? input, WebMcpNativeInvocationContext context) async =>
              'null',
        ),
        throwsA(
          isA<WebMcpNativeBoundaryException>().having(
            (WebMcpNativeBoundaryException e) => e.reason,
            'reason',
            WebMcpNativeReasonCode.registrationFailed,
          ),
        ),
      );
    },
  );

  test(
    'publisher callbacks return bounded native values when opted in',
    () async {
      final Map<String, JSFunction> callbacks = <String, JSFunction>{};
      final JSObject context = JSObject();
      context.setProperty(
        'registerTool'.toJS,
        ((JSObject definition, JSObject options) {
          callbacks[definition.getProperty<JSString>('name'.toJS).toDart] =
              definition.getProperty<JSFunction>('execute'.toJS);
          return Future<JSAny?>.value(null).toJS;
        }).toJS,
      );
      _installModelContext(context);

      final WebMcp registry = WebMcp.instance;
      addTearDown(registry.reset);
      final WebMcpNativePublisher publisher = WebMcpNativePublisher();
      addTearDown(publisher.detach);
      var calls = 0;
      Object? result;
      Object? failure;
      for (final bool typed in <bool>[false, true]) {
        registry.registerTool(
          WebMcpTool(
            name: typed ? 'native.typed' : 'native.legacy',
            description: 'Native callback fixture',
            outputSchema: typed ? const <String, Object?>{} : null,
            handler: (Map<String, Object?> args) {
              calls++;
              if (failure case final Object error) {
                throw error;
              }
              return result;
            },
          ),
        );
      }
      await publisher.attach();

      Future<JSAny?> execute(String name, [JSObject? options]) {
        final JSPromise<JSAny?> promise =
            callbacks[name]!.callAsFunction(null, JSObject(), options)!
                as JSPromise<JSAny?>;
        return promise.toDart;
      }

      const List<Object?> values = <Object?>[
        <String, Object?>{
          'result': <Object?>[1, true, null],
          '__proto__': <String, Object?>{'label': 'own property'},
        },
        <Object?>['array', 1, null],
        'ordinary',
        '',
        '42',
        42.5,
        false,
        null,
      ];
      for (final Object? value in values) {
        result = value;
        final JSAny? typed = await execute('native.typed');
        expect(
          switch (value) {
            null => typed.isNull,
            String() => typed.isA<JSString>(),
            num() => typed.isA<JSNumber>(),
            bool() => typed.isA<JSBoolean>(),
            List<Object?>() => typed.isA<JSArray<JSAny?>>(),
            _ => typed.isA<JSObject>(),
          },
          isTrue,
          reason: 'Unexpected JavaScript type for ${jsonEncode(value)}',
        );
        expect(jsonDecode(_stringify(typed).toDart), value);
        final JSAny? legacy = await execute('native.legacy');
        expect(legacy.isA<JSString>(), isTrue);
        expect((legacy as JSString).toDart, jsonEncode(value));
      }

      Map<String, Object?> error(
        String code, {
        Map<String, Object?>? details,
      }) => <String, Object?>{
        'ok': false,
        'error': <String, Object?>{
          'code': code,
          'retryable': false,
          'details': ?details,
        },
      };
      Future<void> expectFailure(
        Map<String, Object?> expected, [
        JSObject? options,
      ]) async {
        final JSAny? typed = await execute('native.typed', options);
        expect(typed.isA<JSObject>(), isTrue);
        expect(jsonDecode(_stringify(typed).toDart), expected);
        final JSAny? legacy = await execute('native.legacy', options);
        expect(legacy.isA<JSString>(), isTrue);
        expect((legacy as JSString).toDart, jsonEncode(expected));
      }

      failure = StateError('Private exception text');
      await expectFailure(error('handlerFailed'));
      failure = WebMcpToolException(
        code: 'domainError',
        retryable: false,
        details: const <String, Object?>{'field': 'name'},
      );
      await expectFailure(
        error('domainError', details: <String, Object?>{'field': 'name'}),
      );
      failure = null;

      final JSObject brokenOptions = JSObject();
      _defineProperty(
        brokenOptions,
        'signal',
        <String, JSFunction>{
              'get': (() {
                throw StateError('Private browser error');
              } as void Function()).toJS,
            }.jsify()!
            as JSObject,
      );
      final int callsBeforeFallback = calls;
      await expectFailure(error('invalidInput'), brokenOptions);
      expect(calls, callsBeforeFallback);

      result = 'x' * (webMcpNativeMaxJsonBytes - 2);
      final JSAny? atLimit = await execute('native.typed');
      expect((atLimit as JSString).toDart, result);
      Object? deep;
      for (var depth = 0; depth <= webMcpNativeMaxJsonDepth; depth++) {
        deep = <Object?>[deep];
      }
      final List<Object?> invalidOutputs = <Object?>[
        'x' * (webMcpNativeMaxJsonBytes - 1),
        deep,
        Object(),
        double.nan,
      ];
      for (final Object? invalid in invalidOutputs) {
        result = invalid;
        await expectFailure(error('invalidOutput'));
      }
    },
  );

  for (final capability in capabilities) {
    test('activity targets with activation=${capability.activate} and '
        'cancellation=${capability.cancel}', () {
      final EventTarget context = EventTarget();
      if (capability.activate) {
        context.setProperty('ontoolactivated'.toJS, null);
      }
      if (capability.cancel) {
        context.setProperty('ontoolcancel'.toJS, null);
      }
      _installModelContext(context);
      const BrowserWebMcpNativeBoundary boundary =
          BrowserWebMcpNativeBoundary();
      addTearDown(boundary.unsubscribeToolActivity);

      void dispatchBothTargets() {
        _dispatchActivity(context, 'toolactivated', 'context.started'.toJS);
        _dispatchActivity(window, 'toolactivated', 'window.started'.toJS);
        _dispatchActivity(context, 'toolcancel', 'context.cancelled'.toJS);
        _dispatchActivity(window, 'toolcancel', 'window.cancelled'.toJS);
      }

      final List<(WebMcpNativeToolActivityKind, String)> expected =
          <(WebMcpNativeToolActivityKind, String)>[
            (
              WebMcpNativeToolActivityKind.started,
              capability.activate ? 'context.started' : 'window.started',
            ),
            (
              WebMcpNativeToolActivityKind.cancelled,
              capability.cancel ? 'context.cancelled' : 'window.cancelled',
            ),
          ];
      final List<WebMcpNativeToolActivity> first = <WebMcpNativeToolActivity>[];
      expect(boundary.subscribeToolActivity(first.add), isTrue);
      dispatchBothTargets();
      final EventTarget activationTarget = capability.activate
          ? context
          : window;
      activationTarget.dispatchEvent(Event('toolactivated'));
      _dispatchActivity(activationTarget, 'toolactivated', 7.toJS);
      expect(
        first.map((activity) => (activity.kind, activity.toolName)),
        expected,
      );

      document.delete(_propertyName.toJS);
      boundary.unsubscribeToolActivity();
      dispatchBothTargets();
      expect(first, hasLength(2));

      _installModelContext(context);
      final List<WebMcpNativeToolActivity> second =
          <WebMcpNativeToolActivity>[];
      expect(boundary.subscribeToolActivity(second.add), isTrue);
      dispatchBothTargets();
      expect(first, hasLength(2));
      expect(
        second.map((activity) => (activity.kind, activity.toolName)),
        expected,
      );
    });
  }

  test('activity uses registered tool-name grammar for both events', () {
    final EventTarget context = EventTarget();
    context.setProperty('ontoolactivated'.toJS, null);
    _installModelContext(context);
    const BrowserWebMcpNativeBoundary boundary = BrowserWebMcpNativeBoundary();
    addTearDown(boundary.unsubscribeToolActivity);
    final List<WebMcpNativeToolActivity> activities =
        <WebMcpNativeToolActivity>[];
    expect(boundary.subscribeToolActivity(activities.add), isTrue);

    final String maximumName = 'Az0_-.ab' * 16;
    for (final String malformed in <String>[
      '',
      ' \t',
      'invalid name',
      'invalid/name',
      'café',
      'trailing-newline\n',
      '${maximumName}a',
    ]) {
      _dispatchActivity(context, 'toolactivated', malformed.toJS);
      _dispatchActivity(window, 'toolcancel', malformed.toJS);
      expect(
        activities,
        isEmpty,
        reason: 'Rejected name: ${jsonEncode(malformed)}',
      );
    }

    for (final String valid in <String>['Z', maximumName]) {
      _dispatchActivity(context, 'toolactivated', valid.toJS);
      _dispatchActivity(window, 'toolcancel', valid.toJS);
    }
    expect(
      activities.map((activity) => (activity.kind, activity.toolName)),
      <(WebMcpNativeToolActivityKind, String)>[
        (WebMcpNativeToolActivityKind.started, 'Z'),
        (WebMcpNativeToolActivityKind.cancelled, 'Z'),
        (WebMcpNativeToolActivityKind.started, maximumName),
        (WebMcpNativeToolActivityKind.cancelled, maximumName),
      ],
    );
  });

  test(
    'native boundary leaves window activity unsubscribed without context',
    () {
      const BrowserWebMcpNativeBoundary boundary =
          BrowserWebMcpNativeBoundary();
      addTearDown(boundary.unsubscribeToolActivity);
      final List<WebMcpNativeToolActivity> activities =
          <WebMcpNativeToolActivity>[];
      expect(boundary.subscribeToolActivity(activities.add), isFalse);
      _dispatchActivity(window, 'toolactivated', 'window.started'.toJS);
      _dispatchActivity(window, 'toolcancel', 'window.cancelled'.toJS);
      expect(activities, isEmpty);
    },
  );
}
