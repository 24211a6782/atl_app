import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

enum BleLifecycleState {
  idle,
  connecting,
  connected,
  disconnected,
}

class BleService {
  static final Guid serviceUuid = Guid(
    '4fafc201-1fb5-459e-8fcc-c5c9c331914b',
  );

  static final Guid characteristicUuid = Guid(
    'beb5483e-36e1-4688-b7f5-ea07361b26a8',
  );

  BluetoothDevice? connectedDevice;
  BluetoothCharacteristic? dataCharacteristic;

  StreamSubscription<List<ScanResult>>? _scanSubscription;
  StreamSubscription<List<int>>? _dataSubscription;
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;

  VoidCallback? _onUnexpectedDisconnect;
  bool _isIntentionalDisconnect = false;
  int _connectionEpoch = 0;
  BleLifecycleState _lifecycleState = BleLifecycleState.idle;

  BleLifecycleState get lifecycleState => _lifecycleState;
  bool get isConnected => _lifecycleState == BleLifecycleState.connected;

  Stream<BluetoothConnectionState>? get connectionState =>
      connectedDevice?.connectionState;

  void setOnUnexpectedDisconnect(VoidCallback? callback) {
    _onUnexpectedDisconnect = callback;
  }

  /// Internal handler for connection state changes.
  /// Exposed with [visibleForTesting] to allow deterministic unit testing of
  /// replay events and lifecycle transitions without physical hardware.
  @visibleForTesting
  void handleConnectionStateUpdate(BluetoothConnectionState state, {int? epoch}) {
    final targetEpoch = epoch ?? _connectionEpoch;
    if (_connectionEpoch != targetEpoch) {
      // Discard events from obsolete or superseded connections
      return;
    }

    print('BLE connection state: $state for ${connectedDevice?.remoteId ?? "unknown"}');

    if (state == BluetoothConnectionState.connected) {
      _lifecycleState = BleLifecycleState.connected;
    } else if (state == BluetoothConnectionState.disconnected) {
      final wasConnected = (_lifecycleState == BleLifecycleState.connected);
      _lifecycleState = BleLifecycleState.disconnected;

      if (wasConnected && !_isIntentionalDisconnect) {
        print('BLE: Unexpected disconnection detected for ${connectedDevice?.remoteId ?? "unknown"}');
        _onUnexpectedDisconnect?.call();
      } else {
        print('BLE: Disconnect event ignored (wasConnected: $wasConnected, intentional: $_isIntentionalDisconnect)');
      }
    }
  }

  @visibleForTesting
  void setLifecycleStateForTesting(BleLifecycleState state) {
    _lifecycleState = state;
  }

  @visibleForTesting
  int get connectionEpochForTesting => _connectionEpoch;

  // ---------------------------------------------------------
  // SCAN FOR ATL HARDWARE
  // ---------------------------------------------------------

  Future<BluetoothDevice?> scanForDevice() async {
    BluetoothDevice? foundDevice;

    await FlutterBluePlus.stopScan();

    _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
      for (final result in results) {
        final device = result.device;

        print(
          'DEVICE: '
          'name="${device.platformName}" '
          'id="${device.remoteId}" '
          'rssi=${result.rssi}',
        );

        if (device.remoteId.toString().toUpperCase() ==
            'B0:CB:D8:CC:CB:1E') {
          foundDevice = device;

          print(
            '>>> ATL HARDWARE FOUND <<< '
            '${device.platformName} (${device.remoteId})',
          );
        }
      }
    });

    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 10),
    );

    await Future.delayed(const Duration(seconds: 10));

    await FlutterBluePlus.stopScan();

    await _scanSubscription?.cancel();
    _scanSubscription = null;

    return foundDevice;
  }

  // ---------------------------------------------------------
  // CONNECT TO DEVICE
  // ---------------------------------------------------------

  Future<void> connectToDevice(BluetoothDevice device) async {
    // Cancel obsolete subscriptions from any previous connection
    await _connectionSubscription?.cancel();
    await _dataSubscription?.cancel();
    _connectionSubscription = null;
    _dataSubscription = null;

    final int currentEpoch = ++_connectionEpoch;
    _isIntentionalDisconnect = false;
    _lifecycleState = BleLifecycleState.connecting;
    connectedDevice = device;

    // Monitor connection state.
    // The device connection stream can replay an initial 'disconnected' event
    // before connection is established. We only recognize an unexpected disconnection
    // if the connection had previously reached confirmed 'connected' state.
    _connectionSubscription = device.connectionState.listen((state) {
      handleConnectionStateUpdate(state, epoch: currentEpoch);
    });

    try {
      await device.connect(
        timeout: const Duration(seconds: 15),
        license: License.nonprofit,
      );

      if (_connectionEpoch == currentEpoch && !_isIntentionalDisconnect) {
        _lifecycleState = BleLifecycleState.connected;
      }

      print('Connected to: ${device.platformName}');
    } catch (e) {
      if (_connectionEpoch == currentEpoch) {
        _lifecycleState = BleLifecycleState.disconnected;
      }
      rethrow;
    }
  }

  // ---------------------------------------------------------
  // FIND SERVICE AND CHARACTERISTIC
  // ---------------------------------------------------------

  Future<void> discoverServices() async {
    if (connectedDevice == null) {
      throw Exception('No Bluetooth device connected.');
    }

    final services = await connectedDevice!.discoverServices();

    for (final service in services) {
      print('Service found: ${service.uuid}');

      if (service.uuid == serviceUuid) {
        for (final characteristic in service.characteristics) {
          print('Characteristic found: ${characteristic.uuid}');

          if (characteristic.uuid == characteristicUuid) {
            dataCharacteristic = characteristic;

            print('ATL characteristic found!');
          }
        }
      }
    }

    if (dataCharacteristic == null) {
      throw Exception(
        'ATL BLE characteristic was not found.',
      );
    }
  }

  // ---------------------------------------------------------
  // LISTEN FOR BLE NOTIFICATIONS
  // ---------------------------------------------------------

  Future<void> startListening(
    void Function(String message) onMessage,
  ) async {
    if (dataCharacteristic == null) {
      throw Exception(
        'BLE characteristic is not available.',
      );
    }

    await dataCharacteristic!.setNotifyValue(true);

    await _dataSubscription?.cancel();
    final int listenEpoch = _connectionEpoch;

    _dataSubscription =
        dataCharacteristic!.lastValueStream.listen((value) {
      if (_connectionEpoch != listenEpoch) {
        // Discard notifications from stale connections
        return;
      }

      if (value.isEmpty) {
        return;
      }

      final message = utf8.decode(
        value,
        allowMalformed: true,
      );

      print('BLE received: $message');

      onMessage(message);
    });
  }

  // ---------------------------------------------------------
  // DISCONNECT
  // ---------------------------------------------------------

  Future<void> disconnect() async {
    _isIntentionalDisconnect = true;
    _connectionEpoch++; // Invalidate stale callbacks immediately
    _lifecycleState = BleLifecycleState.disconnected;

    await _dataSubscription?.cancel();
    await _scanSubscription?.cancel();
    await _connectionSubscription?.cancel();

    _dataSubscription = null;
    _scanSubscription = null;
    _connectionSubscription = null;

    final deviceToDisconnect = connectedDevice;
    connectedDevice = null;
    dataCharacteristic = null;

    if (deviceToDisconnect != null) {
      try {
        await deviceToDisconnect.disconnect();
      } catch (e) {
        print('Error during device disconnect: $e');
      }
    }

    print('Bluetooth disconnected.');
  }
}