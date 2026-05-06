import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  runApp(const FullSensorApp());
}

class FullSensorApp extends StatelessWidget {
  const FullSensorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تطبيق المستشعر الشامل',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.grey[100],
      ),
      home: const SensorDashboard(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class SensorDashboard extends StatefulWidget {
  const SensorDashboard({super.key});

  @override
  State<SensorDashboard> createState() => _SensorDashboardState();
}

class _SensorDashboardState extends State<SensorDashboard> {
  // 1. متغيرات الهاردوير (Native)
  static const platform = MethodChannel('sensor_info_channel');
  String _hardwareInfo = 'اضغط لمعرفة نوع الشريحة';

  // 2. متغيرات الحركة المستمرة (sensors_plus)
  StreamSubscription<AccelerometerEvent>? _accelSubscription;
  StreamSubscription<UserAccelerometerEvent>? _userAccelSubscription;
  String _dropStatus = "آمن (Safe)";
  String _accidentStatus = "آمن (Safe)";
  String _walkingStatus = "ثابت (Stationary)";

  @override
  void initState() {
    super.initState();
    _startListeningToMovement();
  }

  // دالة لتشغيل مراقبة الحركة الحية
  void _startListeningToMovement() {
    // مراقبة السقوط (Raw Accelerometer)
    _accelSubscription = accelerometerEventStream().listen((AccelerometerEvent event) {
      double magnitude = sqrt(pow(event.x, 2) + pow(event.y, 2) + pow(event.z, 2));
      if (magnitude < 2.0) {
        setState(() => _dropStatus = "⚠️ الهاتف يسقط! (سقوط حر)");
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(() => _dropStatus = "آمن (Safe)");
        });
      }
    });

    // مراقبة الحوادث والمشي (User Accelerometer)
    _userAccelSubscription = userAccelerometerEventStream().listen((UserAccelerometerEvent event) {
      double magnitude = sqrt(pow(event.x, 2) + pow(event.y, 2) + pow(event.z, 2));

      if (magnitude > 30.0) {
        setState(() => _accidentStatus = "🚨 حادث مفاجئ! (قوة عالية)");
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) setState(() => _accidentStatus = "آمن (Safe)");
        });
      }

      if (magnitude > 3.0 && magnitude < 15.0) {
        setState(() => _walkingStatus = "🚶 يتحرك / يمشي");
      } else if (magnitude < 1.0) {
        setState(() => _walkingStatus = "ثابت (Stationary)");
      }
    });
  }

  // دالة لجلب معلومات الهاردوير من نظام أندرويد
  Future<void> _fetchHardwareInfo() async {
    String info;
    try {
      final String result = await platform.invokeMethod('getAccelerometerInfo');
      info = result;
    } on PlatformException catch (e) {
      info = "فشل في جلب البيانات: ${e.message}";
    }

    setState(() {
      _hardwareInfo = info;
    });
  }

  @override
  void dispose() {
    _accelSubscription?.cancel();
    _userAccelSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة تحكم المستشعر'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // القسم الأول: معلومات الهاردوير (Native)
            const Text(
              "تفاصيل الهاردوير (Native Android)",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent),
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(15.0),
                child: Column(
                  children: [
                    Text(
                      _hardwareInfo,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 15),
                    ElevatedButton(
                      onPressed: _fetchHardwareInfo,
                      child: const Text("جلب بيانات الشريحة (MEMS)"),
                    )
                  ],
                ),
              ),
            ),

            const Divider(height: 40, thickness: 2),

            // القسم الثاني: تحليل الحركة اللحظية (Flutter Packages)
            const Text(
              "تحليل الحركة اللحظية (Sensors Plus)",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent),
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 10),
            _buildMovementCard("اكتشاف السقوط", _dropStatus, Colors.orange),
            const SizedBox(height: 10),
            _buildMovementCard("اكتشاف الحوادث", _accidentStatus, Colors.red),
            const SizedBox(height: 10),
            _buildMovementCard("حالة المشي", _walkingStatus, Colors.green),
          ],
        ),
      ),
    );
  }

  // تصميم بطاقات الحركة
  Widget _buildMovementCard(String title, String status, Color alertColor) {
    bool isAlert = status != "آمن (Safe)" && status != "ثابت (Stationary)";
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: isAlert ? alertColor : Colors.transparent, width: 2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold), textDirection: TextDirection.rtl),
        subtitle: Text(
          status,
          style: TextStyle(
              color: isAlert ? alertColor : Colors.grey[700],
              fontWeight: isAlert ? FontWeight.bold : FontWeight.normal
          ),
          textDirection: TextDirection.rtl,
        ),
        trailing: Icon(
          isAlert ? Icons.warning_amber_rounded : Icons.check_circle_outline,
          color: isAlert ? alertColor : Colors.grey,
          size: 30,
        ),
      ),
    );
  }
}