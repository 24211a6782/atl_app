import 'dart:async';
import 'dart:convert';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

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
    connectedDevice = device;

    await device.connect(
      timeout: const Duration(seconds: 15),
      license: License.free,
    );

    print('Connected to: ${device.platformName}');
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

    _dataSubscription =
        dataCharacteristic!.lastValueStream.listen((value) {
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
    await _dataSubscription?.cancel();
    await _scanSubscription?.cancel();

    _dataSubscription = null;
    _scanSubscription = null;

    if (connectedDevice != null) {
      await connectedDevice!.disconnect();
    }

    connectedDevice = null;
    dataCharacteristic = null;

    print('Bluetooth disconnected.');
  }
}