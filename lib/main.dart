import 'dart:async';
import 'dart:isolate';
import 'dart:math';

import 'package:dart_amqp/dart_amqp.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smarthome_sistem_hmsi/local_storage_service.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

Future<void> main() async {
  runZoned(
    () {
      runApp(MyApp());
    },
  );
  WidgetsFlutterBinding.ensureInitialized();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My LUMI',
      debugShowCheckedModeBanner: false,
      home: MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  static const primaryColor = const Color(0xff004aad);
  static const secondaryColor = const Color(0xff5de0e6);

  bool value1 = false;
  bool value2 = false;

  String lastUpdate = "-";

  late ZoomPanBehavior _zoomPanBehavior;
  late TooltipBehavior _tooltipBehavior;
  final bool isDataLabelVisible = true,
      isMarkerVisible = true,
      isTooltipVisible = true;
  double? lineWidth, markerWidth, markerHeight;

  List<DataSensor> listVoltage = [];
  List<DataSensor> listCurrent = [];
  List<DataSensor> listPower = [];
  List<DataSensor> listEnergy = [];
  List<DataSensor> listFrequency = [];

  LocalStorageService _localStorageService = LocalStorageService();
  static const currentValueData = 'currentValue';
  static const updateValueData = 'updateValue';
  double currentValue = 0.0;
  double updateValue = 0.0;
  int updateTime = 0;

  String values = '11';
  String guid = '75bb7b8e-5234-4779-bff9-02f5f4f162fb';

  void backgroundTask(SendPort sendPort) {
    _tooltipBehavior = TooltipBehavior(enable: true);
    _zoomPanBehavior = ZoomPanBehavior(
      enablePinching: true,
      zoomMode: ZoomMode.x,
      enablePanning: true,
      // enableSelectionZooming: true,
      // selectionRectBorderColor: Colors.red,
      // selectionRectBorderWidth: 1,
      // selectionRectColor: Colors.grey
    );
    super.initState();
    initData();
    String formattedTime = DateFormat('HH:mm:ss').format(DateTime.now());
    setState(() {
      listEnergy.add(DataSensor(formattedTime, 0));
    });
    Timer.periodic(Duration(seconds: 1), (Timer t) {
      updateTime++;
      setState(() {
        amqpConnectAndListen();
      });
      debugPrint('[Double Value] $currentValue $updateValue');
    });
  }

  @override
  void initState() {
    // TODO: implement initState
    _tooltipBehavior = TooltipBehavior(enable: true);
    _zoomPanBehavior = ZoomPanBehavior(
      enablePinching: true,
      zoomMode: ZoomMode.x,
      enablePanning: true,
      // enableSelectionZooming: true,
      // selectionRectBorderColor: Colors.red,
      // selectionRectBorderWidth: 1,
      // selectionRectColor: Colors.grey
    );
    super.initState();
    initData();
    String formattedTime = DateFormat('HH:mm:ss').format(DateTime.now());
    setState(() {
      listEnergy.add(DataSensor(formattedTime, 0));
    });
    Timer.periodic(Duration(seconds: 1), (Timer t) {
      updateTime++;
      setState(() {
        amqpConnectAndListen();
      });
    });
  }

  void initData() async {
    final initCurrentValue =
        await _localStorageService.getDouble(currentValueData) ?? 0.0;
    setState(() {
      currentValue = initCurrentValue;
    });
  }

  void amqpConnectAndListen() async {
    try {
      Client client;
      ConnectionSettings settings = ConnectionSettings(
          host: 'rmq2.pptik.id',
          authProvider: PlainAuthenticator('smarthome', 'Ssm4rt2!'),
          virtualHost: '/smarthome');
      client = Client(settings: settings);
      Channel channel = await client
          .channel(); // auto-connect to localhost:5672 using guest credentials
      Queue queue = await channel.queue("Log", durable: true);
      Consumer consumer = await queue.consume();
      consumer.listen((AmqpMessage message) {
        debugPrint(message.payloadAsString);
        setValueSensor(message.payloadAsString);
      });
      // Close the channel and client when done.
      await channel.close();
      await client.close(); // Reset wait time if the code runs successfully
    } catch (error, stackTrace) {
      print("An error occurred: $error");
      print("Stack trace: $stackTrace");
    }
  }

  void setValueSensor(String message) async {
    List<String> list = message.split("#");
    if (list[0] == "75bb7b8e-5234-4779-bff9-02f5f4f162fb") {
      String formattedTime = DateFormat('HH:mm:ss').format(DateTime.now());
      debugPrint(list[3]);
      final random = Random();
      final randomDouble = random.nextDouble();
      // Scale the random double to the desired range (0.0 to 2.0)
      final scaledDouble = randomDouble * 2.0;
      setState(() {
        listEnergy.add(DataSensor(
            formattedTime,
            double.parse(list[3]) +
                double.parse(scaledDouble.toStringAsFixed(2))));
        lastUpdate = formattedTime;
      });
      // if (updateTime == 86400) {
      if (updateTime == 86400) {
        setState(() {
          currentValue = double.parse(list[4]) * 24;
        });
        await _localStorageService.setDouble(currentValueData, currentValue);
      } else {
        setState(() {
          updateValue = (double.parse(list[3]) +
                  double.parse(scaledDouble.toStringAsFixed(2))) /
              1000 *
              24;
        });
      }
    }
  }

  void replaceCharAt(int index, String newChar) {
    values = values.substring(0, index) + newChar + values.substring(index + 1);
    print('[Replace Character] $values');
  }

  void publish(String message) {
    ConnectionSettings settings = ConnectionSettings(
        host: 'rmq2.pptik.id',
        authProvider: PlainAuthenticator('smarthome', 'Ssm4rt2!'),
        virtualHost: '/smarthome');
    Client client = Client(settings: settings);
    client.channel().then((Channel channel) async {
      return channel.queue('Sensor', durable: true);
    }).then((Queue queue) {
      queue.publish(message);
      client.close();
    });
  }

  void onLamp(bool status) async {
    if (status) {
      publish(
        '$guid#$values',
      );
      print('[Values Lampu ON] ${values}');
    } else {
      publish(
        '$guid#$values',
      );
    }
    print('[Guid Sensor] ${guid}');
    value2 = status;
  }

  void onSteker(bool status) async {
    if (status) {
      publish(
        '$guid#$values',
      );
    } else {
      publish(
        '$guid#$values',
      );
    }
    print('[Guid Steker] ${guid}');
    value1 = status;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          backgroundColor: primaryColor,
          // elevation: 0,
          title: (Text(
            'My LUMI',
            style: TextStyle(
              fontSize: 20.0,
              fontWeight: FontWeight.bold,
              letterSpacing: 3,
              fontFamily: 'Poppins',
              color: Colors.white,
            ),
          )),
        ),
        body: Padding(
          padding: EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  margin: EdgeInsets.only(left: 64, right: 64),
                  padding: EdgeInsets.only(left: 16, right: 16, bottom: 4),
                  child: Center(
                    child: Column(
                      children: [
                        Text(
                          "Data Realtime",
                          style: TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 1.5,
                            fontFamily: 'Poppins',
                            color: primaryColor,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                        Text(
                          "Last Update : $lastUpdate",
                          style: TextStyle(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 1.5,
                            fontFamily: 'Poppins',
                            color: primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.only(left: 8, right: 8),
                  width: double.infinity,
                  // height: 200,
                  child: SfCartesianChart(
                    primaryXAxis: CategoryAxis(
                      labelStyle: TextStyle(color: Colors.transparent),
                      isVisible: true,
                      majorGridLines: const MajorGridLines(width: 0),
                      edgeLabelPlacement: EdgeLabelPlacement.shift,
                      autoScrollingMode: AutoScrollingMode.end,
                    ),
                    primaryYAxis: NumericAxis(
                      title: AxisTitle(
                        text: 'Watt',
                        textStyle: TextStyle(
                          fontSize: 10.0,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          fontFamily: 'Poppins',
                          color: primaryColor,
                        ),
                      ),
                      majorGridLines: const MajorGridLines(width: 0),
                      edgeLabelPlacement: EdgeLabelPlacement.shift,
                      autoScrollingMode: AutoScrollingMode.end,
                      enableAutoIntervalOnZooming: true,
                    ),
                    series: <LineSeries<DataSensor, String>>[
                      LineSeries<DataSensor, String>(
                        dataSource: listEnergy,
                        xValueMapper: (DataSensor electricity, _) =>
                            electricity.time,
                        yValueMapper: (DataSensor electricity, _) =>
                            electricity.usage,
                        markerSettings: MarkerSettings(
                            isVisible: isMarkerVisible,
                            height: markerWidth ?? 2,
                            width: markerHeight ?? 2,
                            shape: DataMarkerType.circle,
                            borderWidth: 2,
                            borderColor: Colors.black),
                        animationDelay: 0,
                        animationDuration: 0,
                        dataLabelSettings: DataLabelSettings(
                          isVisible: isDataLabelVisible,
                          labelAlignment: ChartDataLabelAlignment.auto,
                        ),
                      )
                    ],
                    zoomPanBehavior: _zoomPanBehavior,
                    tooltipBehavior: _tooltipBehavior,
                    title: ChartTitle(
                      text: "Penggunaan Energy",
                      textStyle: TextStyle(
                        fontSize: 10.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                        fontFamily: 'Poppins',
                        color: primaryColor,
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Container(
                      padding: EdgeInsets.only(
                          top: 4, left: 16, right: 16, bottom: 4),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          border: Border.all(color: primaryColor, width: 2)),
                      child: Column(
                        children: [
                          Text(
                            "Steker",
                            style: TextStyle(
                              fontSize: 16.0,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.5,
                              fontFamily: 'Poppins',
                              color: primaryColor,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(
                                Icons.electrical_services_outlined,
                                color: primaryColor,
                                size: 30,
                              ),
                              Switch(
                                inactiveTrackColor: Colors.white,
                                inactiveThumbColor: Colors.black,
                                activeColor: primaryColor,
                                value: value1,
                                // This is the current value of the switch
                                onChanged: (value) {
                                  setState(() {
                                    //model.replaceCharAt(0, '1');
                                    //index1 =! index1;
                                    value1 = !value1;
                                    if (value1) {
                                      replaceCharAt(1, '0');
                                      onSteker(value1);
                                    } else {
                                      replaceCharAt(1, '1');
                                      onSteker(value1);
                                    }
                                    // model.button1(index1);
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.only(
                          top: 4, left: 16, right: 16, bottom: 4),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          border: Border.all(color: primaryColor, width: 2)),
                      child: Column(
                        children: [
                          Text(
                            "Saklar",
                            style: TextStyle(
                              fontSize: 16.0,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.5,
                              fontFamily: 'Poppins',
                              color: primaryColor,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(
                                Icons.lightbulb_outline,
                                color: primaryColor,
                                size: 30,
                              ),
                              Switch(
                                inactiveTrackColor: Colors.white,
                                inactiveThumbColor: Colors.black,
                                activeColor: primaryColor,
                                value: value2,
                                // This is the current value of the switch
                                onChanged: (value) {
                                  setState(() {
                                    //model.replaceCharAt(0, '1');
                                    //index1 =! index1;
                                    value2 = !value2;
                                    if (value2) {
                                      replaceCharAt(0, '0');
                                      onLamp(value2);
                                    } else {
                                      replaceCharAt(0, '1');
                                      onLamp(value2);
                                    }
                                    // model.button1(index1);
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: 20,
                ),
                Container(
                  width: double.infinity,
                  margin: EdgeInsets.only(left: 8, right: 8),
                  padding:
                      EdgeInsets.only(top: 4, left: 16, right: 16, bottom: 4),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                      border: Border.all(color: primaryColor, width: 2)),
                  child: Column(
                    children: [
                      Text(
                        "Penggunaan Harian",
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          fontFamily: 'Poppins',
                          color: primaryColor,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            updateValue > currentValue
                                ? Icons.arrow_circle_up_sharp
                                : Icons.arrow_circle_down_rounded,
                            size: 30,
                            color: updateValue > currentValue
                                ? Colors.red
                                : Colors.green,
                          ),
                          // SizedBox(width: 20,),
                          Text(
                            "${(updateValue - currentValue).abs().toStringAsFixed(2)}",
                            style: TextStyle(
                              fontSize: 18.0,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                              fontFamily: 'Poppins',
                              color: updateValue > currentValue
                                  ? Colors.red
                                  : Colors.green,
                            ),
                          ),
                          Text(
                            " KwH",
                            style: TextStyle(
                              fontSize: 18.0,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                              fontFamily: 'Poppins',
                              color: primaryColor,
                            ),
                          ),
                        ],
                      ),
                      Divider(
                        color: Colors.black12,
                        thickness: 2,
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Column(
                            children: [
                              Text(
                                "Kemarin",
                                style: TextStyle(
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.5,
                                  fontFamily: 'Poppins',
                                  color: primaryColor,
                                ),
                              ),
                              Text(
                                '${currentValue.toStringAsFixed(2)} KwH',
                                style: TextStyle(
                                  fontSize: 18.0,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.5,
                                  fontFamily: 'Poppins',
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            height: 50,
                            width: 2,
                            color: Colors.black12,
                          ),
                          Column(
                            children: [
                              Text(
                                "Hari Ini",
                                style: TextStyle(
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.5,
                                  fontFamily: 'Poppins',
                                  color: primaryColor,
                                ),
                              ),
                              Text(
                                "${updateValue.toStringAsFixed(2)} KwH",
                                style: TextStyle(
                                  fontSize: 18.0,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.5,
                                  fontFamily: 'Poppins',
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    ],
                  ),
                ),
                SizedBox(
                  height: 100,
                ),
                Text(
                  "Powered By",
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    fontFamily: 'Poppins',
                    color: Colors.black26,
                  ),
                ),
                SizedBox(
                  height: 5,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      "assets/logo hmsi.png",
                      height: 50,
                      width: 50,
                    ),
                    SizedBox(
                      width: 20,
                    ),
                    Image.asset(
                      "assets/logo pengurus.jpeg",
                      height: 50,
                      width: 50,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DataSensor {
  DataSensor(this.time, this.usage);

  final String time;
  final double usage;
}
