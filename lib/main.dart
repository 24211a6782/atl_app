import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:permission_handler/permission_handler.dart';

import 'firebase_options.dart';
import 'ble_service.dart';
import 'ble_message_parser.dart';
import 'performance_service.dart';
import 'performance_dashboard.dart';
import 'overall_performance.dart';
import 'login_page.dart'; 

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ATL Learning Performance',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
        ),
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}

class BluetoothPage extends StatefulWidget {
  final String? childId;
  final String? childName;
  final String? caretakerId;
  final String? gameId;
  final String? gameName;

  const BluetoothPage({
    super.key,
    this.childId,
    this.childName,
    this.caretakerId,
    this.gameId,
    this.gameName,
  });

  @override
  State<BluetoothPage> createState() => _BluetoothPageState();
}

class _BluetoothPageState extends State<BluetoothPage> {
  // ---------------------------------------------------------
  // SERVICES
  // ---------------------------------------------------------

  final BleService bleService = BleService();

  final PerformanceService performanceService =
      PerformanceService();

  @override
  void initState() {
    super.initState();
    if (widget.childId != null && widget.childId!.trim().isNotEmpty) {
      performanceService.setSessionContext(
        childId: widget.childId,
        caretakerId: widget.caretakerId,
        gameId: widget.gameId,
        gameName: widget.gameName,
      );
    }
  }

  // ---------------------------------------------------------
  // UI STATE
  // ---------------------------------------------------------

  String status = 'Bluetooth disconnected';

  String receivedMessage = 'No data received yet';

  bool isScanning = false;

  bool isConnected = false;

  // ---------------------------------------------------------
  // REQUEST BLUETOOTH PERMISSIONS
  // ---------------------------------------------------------

  Future<bool> requestBluetoothPermissions() async {
    final scanStatus =
        await Permission.bluetoothScan.request();

    final connectStatus =
        await Permission.bluetoothConnect.request();

    debugPrint(
      'Bluetooth Scan permission: $scanStatus',
    );

    debugPrint(
      'Bluetooth Connect permission: $connectStatus',
    );

    return scanStatus.isGranted &&
        connectStatus.isGranted;
  }

  // ---------------------------------------------------------
  // TEST FIREBASE
  // ---------------------------------------------------------

  Future<void> testFirestore() async {
    try {
      await FirebaseFirestore.instance
          .collection('test')
          .doc('connection_test')
          .set({
        'message': 'Flutter connected to Firebase',
        'timestamp': FieldValue.serverTimestamp(),
      });

      debugPrint('FIREBASE TEST: SUCCESS');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Firebase test successful!',
          ),
        ),
      );
    } catch (e) {
      debugPrint('FIREBASE TEST: FAILED');

      debugPrint(e.toString());

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Firebase test failed: $e',
          ),
        ),
      );
    }
  }

  // ---------------------------------------------------------
  // HANDLE PARSED BLE MESSAGE
  // ---------------------------------------------------------

  Future<void> handleParsedMessage(
    Map<String, dynamic> data,
  ) async {
    final type = data['type'];

    debugPrint(
      'Handling BLE message type: $type',
    );

    switch (type) {
      // -----------------------------------------------------
      // MODE
      // -----------------------------------------------------

      case 'MODE':
        final effectiveChildId =
            widget.childId?.trim() ?? performanceService.currentChildId;
        if (effectiveChildId == null || effectiveChildId.isEmpty) {
          debugPrint(
            'Firestore: Cannot start session from MODE. No child selected.',
          );
          break;
        }

        if (performanceService.hasActiveSession) {
          final m = data['mode'];
          if (m is int) {
            await performanceService.updateMode(m);
          }
        } else {
          await performanceService.startSession(
            mode: data['mode'],
            deviceName: 'PatternMatchingGame',
            childId: effectiveChildId,
            caretakerId: widget.caretakerId,
            gameId: widget.gameId,
            gameName: widget.gameName,
          );

          debugPrint(
            'Firestore: New session created for child: $effectiveChildId.',
          );
        }

        break;

      // -----------------------------------------------------
      // START
      // -----------------------------------------------------

      case 'START':
        debugPrint(
          'Game started for mode ${data['mode']}',
        );

        final effectiveChildId =
            widget.childId?.trim() ?? performanceService.currentChildId;
        if (effectiveChildId == null || effectiveChildId.isEmpty) {
          debugPrint(
            'Firestore: Cannot start session from START. No child selected.',
          );
          break;
        }

        if (performanceService.hasActiveSession) {
          final m = data['mode'];
          if (m is int) {
            await performanceService.updateMode(m);
          }
        } else {
          // Create a session if MODE was missed.
          await performanceService.startSession(
            mode: data['mode'],
            deviceName: 'PatternMatchingGame',
            childId: effectiveChildId,
            caretakerId: widget.caretakerId,
            gameId: widget.gameId,
            gameName: widget.gameName,
          );

          debugPrint(
            'Firestore: Session ready for game (child: $effectiveChildId).',
          );
        }

        break;

      // -----------------------------------------------------
      // PATTERN SHOW
      // -----------------------------------------------------

      case 'PATTERN_SHOW':
        debugPrint(
          'Pattern ${data['patternNumber']} shown: '
          '${data['pattern']}',
        );

        break;

      // -----------------------------------------------------
      // BUTTON
      // -----------------------------------------------------

      case 'BUTTON':
        await performanceService.saveButtonResponse(
          mode: data['mode'],
          button: data['button'],
          correct: data['correct'],
          responseTime: data['responseTime'],
        );

        debugPrint(
          'Firestore: Button response stored.',
        );

        break;

      // -----------------------------------------------------
      // PATTERN PERFORMANCE
      // -----------------------------------------------------

      case 'PATTERN_PERFORMANCE':
        await performanceService.savePatternPerformance(
          data,
        );

        debugPrint(
          'Firestore: Pattern performance stored.',
        );

        break;

      // -----------------------------------------------------
      // LEVEL PERFORMANCE
      // -----------------------------------------------------

      case 'LEVEL_PERFORMANCE':
        await performanceService.saveLevelPerformance(
          data,
        );

        debugPrint(
          'Firestore: Level performance stored.',
        );

        await performanceService.endSession();

        debugPrint(
          'Firestore: Session completed.',
        );

        break;

      // -----------------------------------------------------
      // LEVEL SELECTION
      // -----------------------------------------------------

      case 'LEVEL_SELECTION':
        debugPrint(
          'Level selection received.',
        );

        break;

      // -----------------------------------------------------
      // UNKNOWN
      // -----------------------------------------------------

      case 'UNKNOWN':
        debugPrint(
          'Unknown BLE message: ${data['raw']}',
        );

        break;

      // -----------------------------------------------------
      // DEFAULT
      // -----------------------------------------------------

      default:
        debugPrint(
          'Unhandled BLE message type: $type',
        );
    }
  }

  // ---------------------------------------------------------
  // FORMAT BLE MESSAGE FOR PHONE
  // ---------------------------------------------------------

  String formatBleMessage(
    Map<String, dynamic> data,
  ) {
    final type = data['type'];

    switch (type) {
      // -----------------------------------------------------
      // MODE
      // -----------------------------------------------------

      case 'MODE':
        return '''
Game Mode

Mode: ${data['mode']}
''';

      // -----------------------------------------------------
      // START
      // -----------------------------------------------------

      case 'START':
        return '''
Game Started

Mode: ${data['mode']}
''';

      // -----------------------------------------------------
      // PATTERN SHOW
      // -----------------------------------------------------

      case 'PATTERN_SHOW':
        return '''
Pattern ${data['patternNumber']}

Mode: ${data['mode']}
Length: ${data['length']}
Pattern: ${data['pattern']}
''';

      // -----------------------------------------------------
      // BUTTON
      // -----------------------------------------------------

      case 'BUTTON':
        return '''
Button Pressed: ${data['button']}

Mode: ${data['mode']}
Correct: ${data['correct'] == true ? 'Yes' : 'No'}
Response Time: ${data['responseTime']} ms
''';

      // -----------------------------------------------------
      // PATTERN PERFORMANCE
      // -----------------------------------------------------

      case 'PATTERN_PERFORMANCE':
        return '''
Pattern Performance

Mode: ${data['Mode']}
Pattern: ${data['Pattern']}
Total Attempts: ${data['Total Attempts']}
Correct Attempts: ${data['Correct Attempts']}
Wrong Attempts: ${data['Wrong Attempts']}
Accuracy: ${data['Accuracy']}%
Completion Time: ${data['Completion Time']} seconds
''';

      // -----------------------------------------------------
      // LEVEL PERFORMANCE
      // -----------------------------------------------------

      case 'LEVEL_PERFORMANCE':
        return '''
Level Performance

Mode: ${data['Mode']}
Total Patterns: ${data['Total Patterns']}
Total Attempts: ${data['Total Attempts']}
Correct Attempts: ${data['Correct Attempts']}
Wrong Attempts: ${data['Wrong Attempts']}
Accuracy: ${data['Accuracy']}%
Total Completion Time: ${data['Total Completion Time']} seconds
''';

      // -----------------------------------------------------
      // LEVEL SELECTION
      // -----------------------------------------------------

      case 'LEVEL_SELECTION':
        return '''
Level Selection

Level selection received.
''';

      // -----------------------------------------------------
      // UNKNOWN
      // -----------------------------------------------------

      case 'UNKNOWN':
        return '''
Unknown BLE Message

${data['raw']}
''';

      // -----------------------------------------------------
      // DEFAULT
      // -----------------------------------------------------

      default:
        return data.toString();
    }
  }

  // ---------------------------------------------------------
  // SCAN AND CONNECT
  // ---------------------------------------------------------

  Future<void> scanAndConnect() async {
    final effectiveChildId =
        widget.childId?.trim() ?? performanceService.currentChildId;
    if (effectiveChildId == null || effectiveChildId.isEmpty) {
      if (!mounted) return;
      setState(() {
        status = 'Cannot start game: No child selected';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'A valid child must be selected before starting gameplay.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final permissionsGranted =
        await requestBluetoothPermissions();

    if (!permissionsGranted) {
      if (!mounted) return;

      setState(() {
        status =
            'Bluetooth permissions not granted';

        isScanning = false;
      });

      return;
    }

    if (!mounted) return;

    setState(() {
      isScanning = true;

      status =
          'Scanning for ATL hardware...';

      receivedMessage =
          'Waiting for BLE data...';
    });

    try {
      // -----------------------------------------------------
      // SCAN
      // -----------------------------------------------------

      final device =
          await bleService.scanForDevice();

      if (device == null) {
        if (!mounted) return;

        setState(() {
          isScanning = false;

          status =
              'ATL hardware not found';
        });

        return;
      }

      if (!mounted) return;

      setState(() {
        status =
            'ATL hardware found. Connecting...';
      });

      // -----------------------------------------------------
      // CONNECT
      // -----------------------------------------------------

      await bleService.connectToDevice(
        device,
      );

      if (!mounted) return;

      setState(() {
        isConnected = true;

        status =
            'Connected. Discovering BLE services...';
      });

      // -----------------------------------------------------
      // DISCOVER SERVICES
      // -----------------------------------------------------

      await bleService.discoverServices();

      if (!mounted) return;

      setState(() {
        status =
            'Connected and ready. Listening for data...';

        isScanning = false;
      });

      // -----------------------------------------------------
      // LISTEN FOR BLE DATA
      // -----------------------------------------------------

      await bleService.startListening(
        (message) async {
          if (!mounted) return;

          // Parse the raw BLE message.
          final parsedMessage =
              BleMessageParser.parse(message);

          // Raw BLE message.
          debugPrint(
            'BLE received: $message',
          );

          // Parsed BLE message.
          debugPrint(
            'Parsed BLE message: $parsedMessage',
          );

          // Send parsed message to Firestore.
          if (parsedMessage != null) {
            try {
              await handleParsedMessage(
                parsedMessage,
              );
            } catch (e) {
              debugPrint(
                'Firestore error: $e',
              );
            }
          }

          if (!mounted) return;

          // Display readable message on phone.
          setState(() {
            if (parsedMessage != null) {
              receivedMessage =
                  formatBleMessage(
                parsedMessage,
              );
            } else {
              receivedMessage = message;
            }
          });
        },
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isScanning = false;

        isConnected = false;

        status = 'Bluetooth error';

        receivedMessage =
            e.toString();
      });

      debugPrint(
        'Bluetooth error: $e',
      );
    }
  }

  // ---------------------------------------------------------
  // DISCONNECT
  // ---------------------------------------------------------

  Future<void> disconnect() async {
    await bleService.disconnect();

    if (!mounted) return;

    setState(() {
      isConnected = false;

      status =
          'Bluetooth disconnected';

      receivedMessage =
          'No data received yet';
    });
  }

  // ---------------------------------------------------------
  // DISPOSE
  // ---------------------------------------------------------

  @override
  void dispose() {
    bleService.disconnect();

    super.dispose();
  }

  // ---------------------------------------------------------
  // BUILD UI
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ATL Learning Performance',
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.analytics,
            ),
            tooltip: 'Learning Performance',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const PerformanceDashboard(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.school),
            tooltip: 'Overall Performance',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const OverallPerformancePage(),
                ),
              );
            },
          ),
        ],
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [
            const SizedBox(height: 30),

            // -------------------------------------------------
            // BLUETOOTH ICON
            // -------------------------------------------------

            const Icon(
              Icons.bluetooth,
              size: 80,
            ),

            const SizedBox(height: 20),

            // -------------------------------------------------
            // CONNECTION STATUS
            // -------------------------------------------------

            Text(
              status,

              textAlign: TextAlign.center,

              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 30),

            // -------------------------------------------------
            // SCAN & CONNECT BUTTON
            // -------------------------------------------------

            SizedBox(
              width: double.infinity,
              height: 50,

              child: ElevatedButton(
                onPressed:
                    isScanning ||
                            isConnected
                        ? null
                        : scanAndConnect,

                child: Text(
                  isScanning
                      ? 'Scanning...'
                      : 'Scan & Connect',
                ),
              ),
            ),

            const SizedBox(height: 15),

            // -------------------------------------------------
            // TEST FIREBASE BUTTON
            // -------------------------------------------------

            SizedBox(
              width: double.infinity,
              height: 50,

              child: ElevatedButton(
                onPressed: testFirestore,

                child: const Text(
                  'Test Firebase',
                ),
              ),
            ),

            const SizedBox(height: 15),

            // -------------------------------------------------
            // DISCONNECT BUTTON
            // -------------------------------------------------

            if (isConnected)
              SizedBox(
                width: double.infinity,
                height: 50,

                child: OutlinedButton(
                  onPressed: disconnect,

                  child: const Text(
                    'Disconnect',
                  ),
                ),
              ),

            const SizedBox(height: 40),

            // -------------------------------------------------
            // LAST BLE MESSAGE
            // -------------------------------------------------

            Expanded(
              child: Container(
                width: double.infinity,

                padding:
                    const EdgeInsets.all(20),

                decoration: BoxDecoration(
                  borderRadius:
                      BorderRadius.circular(12),

                  border: Border.all(),
                ),

                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      const Text(
                        'Latest Game Data',

                        style: TextStyle(
                          fontSize: 18,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 15),

                      Text(
                        receivedMessage,

                        style:
                            const TextStyle(
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}