import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:gpspro/arguments/DeviceArguments.dart';
import 'package:gpspro/arguments/ReportArguments.dart';
import 'package:gpspro/model/Device.dart';
import 'package:gpspro/model/SensorData.dart';
import 'package:gpspro/screens/CommonMethod.dart';
import 'package:gpspro/services/APIService.dart';
import 'package:gpspro/theme/CustomColor.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart' as m;

class DeviceInfo extends StatefulWidget {
  @override
  _DeviceInfoState createState() => _DeviceInfoState();
}

class _DeviceInfoState extends State<DeviceInfo> {
  static DeviceArguments? args;

  final TextEditingController _customCommand = new TextEditingController();
  List<String> _commands = <String>[];
  List<String> _commandsValue = <String>[];
  int _selectedCommand = 0;
  String _commandSelected = "";
  int _selectedperiod = 0;
  double _dialogHeight = 300.0;
  double _dialogCommandHeight = 150.0;
  Timer? _timer;

  DateTime _selectedFromDate = DateTime.now();
  DateTime _selectedToDate = DateTime.now();
  TimeOfDay _selectedFromTime = TimeOfDay.now();
  TimeOfDay _selectedToTime = TimeOfDay.now();
  Device? device;
  var latLng;
  String address = "-";
  SharedPreferences? prefs;

  String totalDistance = "-";
  String maxSpeed = "-";
  String drivingHours = "-";
  String fuel = "-";

  List<SensorData> sensorValues = [];
  //List<charts.Series>? seriesList;

  bool isLoading = true;

  List<LinearFuel> data = [];

  String? fromDate;
  String? toDate;
  String? fromTime;
  String? toTime;

  @override
  initState() {
    checkPreference();
    super.initState();
  }

  /*
  List<charts.Series<LinearFuel, DateTime>> _createRandomData() {
    return [
      new charts.Series<LinearFuel, DateTime>(
        id: 'Fuel',
        colorFn: (_, __) => charts.MaterialPalette.blue.shadeDefault,
        domainFn: (LinearFuel fuel, _) => fuel.time!,
        measureFn: (LinearFuel fuel, _) => fuel.val,
        data: data,
      )
    ];
  }
   */

  @override
  void dispose() {
    super.dispose();
  }

  void checkPreference() async {
    prefs = await SharedPreferences.getInstance();
    address = ("sharedShowAddress").tr;
    totalDistance = ("sharedLoading").tr;
    maxSpeed = ("sharedLoading").tr;
    drivingHours = ("sharedLoading").tr;
    fuel = ("sharedLoading").tr;
    if (prefs!.get("totalDistance" + "-" + args!.id.toString()) != null) {
      totalDistance = prefs!.getString("totalDistance" + "-" + args!.id.toString())!;
      maxSpeed = prefs!.getString("maxSpeed" + "-" + args!.id.toString())!;
      drivingHours = prefs!.getString("drivingHours" + "-" + args!.id.toString())!;
      fuel = prefs!.getString("fuel" + "-" + args!.id.toString())!;
    }
    setState(() {});
    getTrip();
  }

  void getTrip() {
    DateTime current = DateTime.now();

    String month;
    String day;
    if (current.month < 10) {
      month = "0" + current.month.toString();
    } else {
      month = current.month.toString();
    }

    int dayCon = current.day - 1;
    if (current.day < 10) {
      day = "0" + dayCon.toString();
    } else {
      day = dayCon.toString();
    }
    var start = DateTime.parse("${current.year}-"
        "${month.padLeft(2, '0')}-"
        "${day.padLeft(2, '0')} "
        "00:00:00");

    var end = DateTime.parse("${current.year}-"
        "${month.padLeft(2, '0')}-"
        "${day.padLeft(2, '0')} "
        "24:00:00");

    fromDate = formatDateReport(start.toString());
    toDate = formatDateReport(end.toString());
    fromTime = formatTimeReport(start.toString());
    toTime = formatTimeReport(end.toString());

    APIService.getHistory(args!.id.toString(), fromDate!, fromTime!, toDate!, toTime!).then((value) => {
          totalDistance = value!.distance_sum!,
          maxSpeed = value.top_speed!,
          drivingHours = value.move_duration!,
          if (value.fuel_consumption != null)
            {
              fuel = value.fuel_consumption!,
            }
          else
            {fuel = "0 L"},
          prefs!.setString("totalDistance" + "-" + args!.id.toString(), totalDistance),
          prefs!.setString("maxSpeed" + "-" + args!.id.toString(), maxSpeed),
          prefs!.setString("drivingHours" + "-" + args!.id.toString(), drivingHours),
          setState(() {})
        });

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    args = ModalRoute.of(context)!.settings.arguments as DeviceArguments;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: Text(
          args!.name,
          style: TextStyle(
            color: Color(0xFF1976D2),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: IconThemeData(
          color: Color(0xFF1976D2),
        ),
      ),
      body: SingleChildScrollView(child: loadDevice()),
    );
  }

  Widget loadDevice() {
    return Column(
      children: <Widget>[
        SizedBox(height: 20),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Color(0xFF1976D2).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.device_hub_rounded,
                      color: Color(0xFF1976D2),
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Text(
                      ("model").tr + " : ",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      args!.device.deviceData.deviceModel ?? "",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1976D2),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 20),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: tripDistance(),
        ),
        SizedBox(height: 16),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: positionDetails(),
        ),
        SizedBox(height: 16),
        sensorInfo(),
        SizedBox(height: 16),
        bottomButton(),
        SizedBox(height: 20),
      ],
    );
  }

  String getAddress(lat, lng) {
    setState(() {});
    if (lat != null) {
      APIService.getGeocoderAddress(lat, lng).then((value) => {
            if (value != null)
              {
                address = value,
                setState(() {}),
              }
            else
              {address = "Dirección no encontrada", setState(() {})}
          });
    } else {
      address = "Dirección no encontrada";
    }
    return address;
  }

  Widget positionDetails() {
    if (args!.device != null) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(children: <Widget>[
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Color(0xFF1976D2).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.location_on_rounded,
                    color: Color(0xFF1976D2),
                    size: 24,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Text(
                    ('deviceInfo').tr,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 20),
            _buildDetailRow(
              Icons.location_on_outlined,
              ('address').tr,
              address,
              Colors.red,
              onTap: () {
                address = "Procesando....";
                setState(() {});
                getAddress(args!.device.lat, args!.device.lng);
              },
            ),
            Divider(height: 20),
            _buildDetailRow(
              Icons.update_rounded,
              ('lastUpdate').tr,
              args!.device.time,
              Colors.blue,
            ),
            Divider(height: 20),
            _buildDetailRow(
              Icons.timer_rounded,
              ('stopDuration').tr,
              args!.device.stopDuration,
              Colors.orange,
            ),
            Divider(height: 20),
            _buildDetailRow(
              Icons.person_rounded,
              ('sharedDrivers').tr,
              args!.device.driver,
              Colors.purple,
            ),
          ]),
        ),
      );
    } else {
      return Container();
    }
  }

  Widget _buildDetailRow(IconData icon, String label, String value, Color color, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: onTap != null ? Colors.blue : Colors.black87,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget tripDistance() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(children: <Widget>[
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Color(0xFF1976D2).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.calendar_today_rounded,
                  color: Color(0xFF1976D2),
                  size: 24,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Text(
                  ('summaryPreviousDay').tr,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 20),
          _buildInfoRow(Icons.route_rounded, ('travelledDistance').tr, totalDistance, Colors.green),
          Divider(height: 20),
          _buildInfoRow(Icons.speed_rounded, ('maxSpeed').tr, maxSpeed, Colors.orange),
          Divider(height: 20),
          _buildInfoRow(Icons.local_gas_station_rounded, ('fuel').tr, fuel, Colors.blue),
        ]),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget bottomButton() {
    return Container(
      margin: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildActionButton(
              Icons.repeat_outlined,
              ("history").tr,
              Color(0xFF1976D2),
              () {
                showReportDialog(context, ('history').tr);
              },
            ),
            Container(
              height: 50,
              width: 1,
              color: Colors.grey[200],
            ),
            _buildActionButton(
              Icons.settings_remote_rounded, 
              ("commandTitle").tr,
              Colors.green,
              () {
                showSavedCommandDialog(context);
              },
            ),
            Container(
              height: 50,
              width: 1,
              color: Colors.grey[200],
            ),
            _buildActionButton(
              Icons.analytics_rounded,
              ('report').tr,
              Colors.orange,
              () {
                showReportDialog(context, ('report').tr);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
            SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  void showCommandDialog(BuildContext context, dynamic device) {
    _commands.clear();
    _commandsValue.clear();
    Dialog simpleDialog = Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: StatefulBuilder(builder: (BuildContext context, StateSetter setState) {
          Iterable list;
          APIService.getSendCommands(device['id'].toString()).then((value) => {
                if (value!.body != null)
                  {
                    list = json.decode(value.body)["commands"],
                    if (_commands.length == 0)
                      {
                        list.forEach((element) {
                          _commands.add(element["title"]);
                          _commandsValue.add(element["id"]);
                        }),
                        setState(() {}),
                      }
                  },
              });

          return Container(
            height: _dialogCommandHeight,
            width: 300.0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: <Widget>[
                Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(left: 10, right: 10, top: 20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          new Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              new Text(('commandTitle').tr),
                            ],
                          ),
                          new Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
                            _commands.length > 0
                                ? new DropdownButton<String>(
                                    hint: new Text(('select_command').tr),
                                    value: _commands[_selectedCommand],
                                    items: _commands.map((String value) {
                                      return new DropdownMenuItem<String>(
                                        value: value,
                                        child: new Text(
                                          (value) != null ? (value) : value,
                                          style: TextStyle(),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      print(value);
                                      setState(() {
                                        if (value == "Custom Command") {
                                          _dialogCommandHeight = 200.0;
                                        } else {
                                          _dialogCommandHeight = 150.0;
                                        }
                                        _commandSelected = value!;
                                        _selectedCommand = _commands.indexOf(value);
                                        print(_selectedCommand);
                                      });
                                    },
                                  )
                                : new CircularProgressIndicator(),
                          ]),
                          _commandSelected == "Custom Command"
                              ? new Container(
                                  child: new TextField(
                                    controller: _customCommand,
                                    decoration: new InputDecoration(labelText: ('commandCustom').tr),
                                  ),
                                )
                              : new Container(),
                          new Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                onPressed: () {
                                  Navigator.of(context).pop();
                                },
                                child: Text(
                                  ('cancel').tr,
                                  style: TextStyle(fontSize: 18.0, color: Colors.white),
                                ),
                              ),
                              SizedBox(
                                width: 20,
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: CustomColor.primaryColor),
                                onPressed: () {
                                  sendSystemCommand(device);
                                },
                                child: Text(
                                  ('ok').tr,
                                  style: TextStyle(fontSize: 18.0, color: Colors.white),
                                ),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  ],
                )
              ],
            ),
          );
        }));
    showDialog(context: context, builder: (BuildContext context) => simpleDialog);
  }

  Widget sensorInfo() {
    double width = MediaQuery.of(context).size.width;
    double fontWidth = MediaQuery.of(context).size.aspectRatio;

    List<Widget> sensors = [];
    double iconWidth = 30;

    int fuel = 0;

    if (args!.device.sensors != []) {
      try {
        args!.device.sensors.forEach((sensor) {
          if (sensor['value'] != null) {
            sensors.add(Container(
                width: width / 4,
                height: width * 0.2,
                child:
                    Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.center, children: <Widget>[
                  Image.asset(
                    "assets/images/sensors/" + sensor['type'] + ".png",
                    width: iconWidth,
                    height: iconWidth,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        Icons.sensors,
                        size: iconWidth,
                        color: Colors.grey[600],
                      );
                    },
                  ),
                  Text(sensor["name"], style: TextStyle(fontSize: fontWidth * 20)),
                  Text(
                    sensor['value'],
                    style: TextStyle(fontSize: fontWidth * 20),
                  )
                ])));
          }

          if (sensor['type'] == "fuel_tank") {
            fuel = sensor['val'];
          }
        });
      } catch (e) {}

      String maintenance = ("nextMaintenance").tr + ":", tires = ("tireChange").tr + ":";
      if (args!.device.services != null) {
        args!.device.services.forEach((element) {
          if (element['name'] == "Maintenance") {
            maintenance = element['name'] + " " + element['value'];
          } else if (element['name'] == "Tires") {
            tires = element['name'] + " " + element['value'];
          }
        });
      }

      return Container(
          padding: EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                  child: Text(
                ('sensors').tr,
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold),
              )),
              SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: sensors,
                  )),
              //        Center(
              //        child:  ElevatedButton(
              //        style: ElevatedButton.styleFrom(textStyle: const TextStyle(fontSize: 20)),
              //      onPressed: () {
              //      Navigator.pushNamed(context, "/reportFuel",
              //        arguments: ReportArguments(args!.id, fromDate!,
              //          fromTime!, toDate!, toTime!, args!.name, 10));
              //   },
              // child: Text(
              //   ('fuelReport').tr,
              // style: TextStyle(fontSize: 16)),
              //  ),
              //  ),
              // Center(
              //     child:Text(
              //       ("fuel"),
              //       textAlign: TextAlign.center,
              //       style: TextStyle(fontWeight: FontWeight.bold),
              //     )),
              const Padding(
                padding: EdgeInsets.all(10),
              ),
              // seriesList != null ? Container(
              //     child: SingleChildScrollView(
              // scrollDirection: Axis.horizontal,
              // child:Row(
              //       mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              //       children: [
              //          new Container(
              //           width: MediaQuery.of(context).size.width / 0.5,
              //             child: AspectRatio(
              //               aspectRatio: 1.70,
              //               child: Container(
              //                 decoration: const BoxDecoration(
              //                     borderRadius: BorderRadius.all(
              //                       Radius.circular(18),
              //                     ),),
              //                 child: seriesList != null ? charts.TimeSeriesChart(seriesList,
              //                     animate: true,
              //                   dateTimeFactory: const charts.LocalDateTimeFactory(),
              //                   behaviors: [new charts.PanAndZoomBehavior()],
              //                 ) : Container()
              //               ),
              //             ))
              //
              //       ],
              //     )),
              // ): isLoading ? Center(child:CircularProgressIndicator()) : Center(child:Text(("noData"))),
              const Padding(
                padding: EdgeInsets.all(10),
              ),
              // Center(
              //   child: Column(
              //     mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              //     crossAxisAlignment: CrossAxisAlignment.center,
              //     children: [
              //       const Padding(
              //         padding: EdgeInsets.all(5),
              //       ),
              //       Text(
              //         ("sharedMaintenance").tr,
              //         textAlign: TextAlign.center,
              //         style: TextStyle(fontWeight: FontWeight.bold),
              //       ),
              //
              //       Row(
              //         children: [
              //           Image.asset("assets/images/sensors/main.png",
              //             width: iconWidth,
              //             height: iconWidth,),
              //           Container(
              //               width: 120,
              //               child:Text(maintenance, style: TextStyle(fontSize:12,overflow: TextOverflow.ellipsis), maxLines: 3,))
              //         ],
              //       ),
              //       Padding(padding: EdgeInsets.all(5)),
              //       Row(
              //         children: [
              //           Image.asset("assets/images/sensors/tier.png",  width: iconWidth,
              //             height: iconWidth,),
              //           Container(
              //               width: 120,
              //               child:Text(tires, style: TextStyle(fontSize:12,overflow: TextOverflow.ellipsis), maxLines: 3,))
              //         ],
              //       ),
              //     ],
              //   ),
              // )
            ],
          ));
    } else {
      return new Container();
    }
  }

  void showSavedCommandDialog(BuildContext context) {
    _commands.clear();
    _commandsValue.clear();
    Dialog simpleDialog = Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: StatefulBuilder(builder: (BuildContext context, StateSetter setState) {
          Iterable list;
          APIService.getSavedCommands(args!.id.toString()).then((value) => {
                if (value!.body != null)
                  {
                    list = json.decode(value.body),
                    if (_commands.length == 0)
                      {
                        list.forEach((element) {
                          _commands.add(element["title"]);
                          _commandsValue.add(element["type"]);
                        }),
                        setState(() {}),
                      }
                    else
                      {
                        // Fluttertoast.showToast(
                        //     msg: AppLocalizations.of(context)
                        //         .translate("noData"),
                        //     toastLength: Toast.LENGTH_SHORT,
                        //     gravity: ToastGravity.CENTER,
                        //     timeInSecForIosWeb: 1,
                        //     backgroundColor: Colors.black54,
                        //     textColor: Colors.white,
                        //     fontSize: 16.0),
                        // Navigator.pop(context)
                      }
                  }
                else
                  {
                    // Fluttertoast.showToast(
                    //     msg: ("noData"),
                    //     toastLength: Toast.LENGTH_SHORT,
                    //     gravity: ToastGravity.CENTER,
                    //     timeInSecForIosWeb: 1,
                    //     backgroundColor: Colors.black54,
                    //     textColor: Colors.white,
                    //     fontSize: 16.0),
                    // Navigator.pop(context)
                  }
              });

          return Container(
            constraints: BoxConstraints(
              minHeight: 280,
              maxHeight: _dialogCommandHeight == 200.0 ? 380.0 : 300.0,
            ),
            width: 320.0,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // Header
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFF00897B).withOpacity(0.1),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(
                          color: Color(0xFF00897B).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.settings_remote_rounded,
                          color: Color(0xFF00897B),
                          size: 24,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ('commandTitle').tr,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              ('select_command').tr,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Content
                Flexible(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // Dropdown
                          _commands.length > 0
                              ? Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.grey[300]!),
                                  ),
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.list_rounded,
                                        color: Color(0xFF00897B),
                                        size: 20,
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            isExpanded: true,
                                            value: _commands[_selectedCommand],
                                            icon: Icon(
                                              Icons.keyboard_arrow_down_rounded,
                                              color: Color(0xFF00897B),
                                            ),
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.black87,
                                            ),
                                            items: _commands.map((String value) {
                                              return DropdownMenuItem<String>(
                                                value: value,
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      Icons.flash_on_rounded,
                                                      size: 16,
                                                      color: Color(0xFF00897B),
                                                    ),
                                                    SizedBox(width: 6),
                                                    Expanded(
                                                      child: Text(
                                                        (value) != null ? (value) : value,
                                                        style: TextStyle(fontSize: 14),
                                                        maxLines: 2,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            }).toList(),
                                            onChanged: (value) {
                                              setState(() {
                                                if (value == "Custom Command") {
                                                  _dialogCommandHeight = 200.0;
                                                } else {
                                                  _dialogCommandHeight = 150.0;
                                                }
                                                _commandSelected = value!;
                                                _selectedCommand = _commands.indexOf(value);
                                              });
                                            },
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(20),
                                    child: CircularProgressIndicator(
                                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00897B)),
                                    ),
                                  ),
                                ),
                          
                          // Custom command field
                          if (_commandSelected == "Custom Command") ...[
                            SizedBox(height: 12),
                            Container(
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey[200]!),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.edit_rounded,
                                    color: Color(0xFF00897B),
                                    size: 20,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: _customCommand,
                                      decoration: InputDecoration(
                                        hintText: ('commandCustom').tr,
                                        hintStyle: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey[500],
                                        ),
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                        focusedBorder: UnderlineInputBorder(
                                          borderSide: BorderSide(
                                            color: Color(0xFF00897B),
                                            width: 2,
                                          ),
                                        ),
                                      ),
                                      style: TextStyle(fontSize: 14),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                
                // Action buttons
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[300],
                            foregroundColor: Colors.black87,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          child: Text(
                            ('cancel').tr,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF00897B),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            sendCommand();
                          },
                          child: Text(
                            ('ok').tr,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }));
    showDialog(context: context, builder: (BuildContext context) => simpleDialog);
  }

  void sendCommand() {
    Map<String, String> requestBody;
    if (_commandSelected == "Custom Command") {
      requestBody = <String, String>{
        'id': "",
        'device_id': args!.id.toString(),
        'type': _commandsValue[_selectedCommand],
        'data': _customCommand.text
      };
    } else {
      requestBody = <String, String>{'id': "", 'device_id': args!.id.toString(), 'type': _commandsValue[_selectedCommand]};
    }

    APIService.sendCommands(requestBody).then((res) => {
          if (res.statusCode == 200)
            {
              Fluttertoast.showToast(
                  msg: ('command_sent').tr,
                  toastLength: Toast.LENGTH_SHORT,
                  gravity: ToastGravity.CENTER,
                  timeInSecForIosWeb: 1,
                  backgroundColor: Colors.green,
                  textColor: Colors.white,
                  fontSize: 16.0),
              Navigator.of(context).pop()
            }
          else
            {
              Fluttertoast.showToast(
                  msg: ('errorMsg').tr,
                  toastLength: Toast.LENGTH_SHORT,
                  gravity: ToastGravity.CENTER,
                  timeInSecForIosWeb: 1,
                  backgroundColor: Colors.black54,
                  textColor: Colors.white,
                  fontSize: 16.0),
              Navigator.of(context).pop()
            }
        });
  }

  void sendSystemCommand(dynamic device) {
    Map<String, String> requestBody;
    if (_commandSelected == "Custom Command") {
      requestBody = <String, String>{
        'id': "",
        'device_id': device['id'].toString(),
        'type': _commandsValue[_selectedCommand],
        'data': _customCommand.text
      };
    } else {
      requestBody = <String, String>{'id': "", 'device_id': device['id'].toString(), 'type': _commandsValue[_selectedCommand]};
    }

    print(requestBody.toString());

    APIService.sendCommands(requestBody).then((res) => {
          if (res.statusCode == 200)
            {
              Fluttertoast.showToast(
                  msg: ('command_sent').tr,
                  toastLength: Toast.LENGTH_SHORT,
                  gravity: ToastGravity.CENTER,
                  timeInSecForIosWeb: 1,
                  backgroundColor: Colors.green,
                  textColor: Colors.white,
                  fontSize: 16.0),
              Navigator.of(context).pop()
            }
          else
            {
              Fluttertoast.showToast(
                  msg: ('errorMsg').tr,
                  toastLength: Toast.LENGTH_SHORT,
                  gravity: ToastGravity.CENTER,
                  timeInSecForIosWeb: 1,
                  backgroundColor: Colors.black54,
                  textColor: Colors.white,
                  fontSize: 16.0),
              Navigator.of(context).pop()
            }
        });
  }

  void showReportDialog(BuildContext context, String heading) {
    Dialog simpleDialog = Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.0),
      ),
      child: StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return Container(
            constraints: BoxConstraints(maxHeight: _dialogHeight),
            width: 320.0,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // Header
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFF1976D2).withOpacity(0.1),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(
                          color: Color(0xFF1976D2).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.history_rounded,
                          color: Color(0xFF1976D2),
                          size: 24,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              heading,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              ('sharedSelect').tr,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Content
                Flexible(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        children: <Widget>[
                          // Radio buttons
                          _buildRadioOption(
                            context,
                            setState,
                            0,
                            ('reportToday').tr,
                            Icons.today_rounded,
                          ),
                          SizedBox(height: 6),
                          _buildRadioOption(
                            context,
                            setState,
                            1,
                            ('reportYesterday').tr,
                            Icons.calendar_today_rounded,
                          ),
                          SizedBox(height: 6),
                          _buildRadioOption(
                            context,
                            setState,
                            2,
                            ('reportThisWeek').tr,
                            Icons.date_range_rounded,
                          ),
                          SizedBox(height: 6),
                          _buildRadioOption(
                            context,
                            setState,
                            3,
                            ('reportCustom').tr,
                            Icons.event_rounded,
                          ),
                          
                          // Custom date/time pickers
                          if (_selectedperiod == 3) ...[
                            SizedBox(height: 12),
                            Container(
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey[200]!),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ('from').tr,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildDateTimeButton(
                                          context,
                                          setState,
                                          formatReportDate(_selectedFromDate),
                                          Icons.calendar_today_rounded,
                                          () => _selectFromDate(context, setState),
                                        ),
                                      ),
                                      SizedBox(width: 6),
                                      Expanded(
                                        child: _buildDateTimeButton(
                                          context,
                                          setState,
                                          formatReportTime(_selectedFromTime),
                                          Icons.access_time_rounded,
                                          () => _selectFromTime(context, setState),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 10),
                                  Text(
                                    ('to').tr,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildDateTimeButton(
                                          context,
                                          setState,
                                          formatReportDate(_selectedToDate),
                                          Icons.calendar_today_rounded,
                                          () => _selectToDate(context, setState),
                                        ),
                                      ),
                                      SizedBox(width: 6),
                                      Expanded(
                                        child: _buildDateTimeButton(
                                          context,
                                          setState,
                                          formatReportTime(_selectedToTime),
                                          Icons.access_time_rounded,
                                          () => _selectToTime(context, setState),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                
                // Action buttons
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[300],
                            foregroundColor: Colors.black87,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          child: Text(
                            ('cancel').tr,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF1976D2),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            showReport(heading);
                          },
                          child: Text(
                            ('reportShow').tr,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    showDialog(context: context, builder: (BuildContext context) => simpleDialog);
  }

  Widget _buildRadioOption(BuildContext context, StateSetter setState, int value, String label, IconData icon) {
    bool isSelected = _selectedperiod == value;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedperiod = value;
          if (value == 3) {
            _dialogHeight = 520.0;
          } else {
            _dialogHeight = 380.0;
          }
        });
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Color(0xFF1976D2).withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? Color(0xFF1976D2) : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isSelected ? Color(0xFF1976D2).withOpacity(0.2) : Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: isSelected ? Color(0xFF1976D2) : Colors.grey[600],
                size: 18,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? Color(0xFF1976D2) : Colors.black87,
                ),
              ),
            ),
            Radio<int>(
              value: value,
              groupValue: _selectedperiod,
              onChanged: (int? newValue) {
                setState(() {
                  _selectedperiod = newValue!;
                  if (newValue == 3) {
                    _dialogHeight = 520.0;
                  } else {
                    _dialogHeight = 380.0;
                  }
                });
              },
              activeColor: Color(0xFF1976D2),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateTimeButton(BuildContext context, StateSetter setState, String text, IconData icon, VoidCallback onPressed) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF1976D2),
        elevation: 0,
        padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: Colors.grey[300]!),
        ),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectFromDate(BuildContext context, StateSetter setState) async {
    final DateTime? picked =
        await showDatePicker(context: context, initialDate: _selectedFromDate, firstDate: DateTime(2015, 8), lastDate: DateTime(2101));
    if (picked != null && picked != _selectedFromDate)
      setState(() {
        _selectedFromDate = picked;
      });
  }

  Future<void> _selectToDate(BuildContext context, StateSetter setState) async {
    final DateTime? picked =
        await showDatePicker(context: context, initialDate: _selectedToDate, firstDate: DateTime(2015, 8), lastDate: DateTime(2101));
    if (picked != null && picked != _selectedToDate)
      setState(() {
        _selectedToDate = picked;
      });
  }

  Future<void> _selectFromTime(BuildContext context, StateSetter setState) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (BuildContext context, Widget? child) {
        return Directionality(
          textDirection: m.TextDirection.rtl,
          child: child != null ? child : new Container(),
        );
      },
    );
    if (picked != null && picked != _selectedFromTime)
      setState(() {
        _selectedFromTime = picked;
      });
  }

  Future<void> _selectToTime(BuildContext context, setState) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (BuildContext context, Widget? child) {
        return Directionality(
          textDirection: m.TextDirection.rtl,
          child: child != null ? child : new Container(),
        );
      },
    );
    if (picked != null && picked != _selectedToTime)
      setState(() {
        _selectedToTime = picked;
      });
  }

  void showReport(String heading) {
    String fromDate;
    String toDate;
    String fromTime;
    String toTime;

    DateTime current = DateTime.now();

    String month;
    String day;
    if (current.month < 10) {
      month = "0" + current.month.toString();
    } else {
      month = current.month.toString();
    }

    if (current.day < 10) {
      day = "0" + current.day.toString();
    } else {
      day = current.day.toString();
    }

    if (_selectedperiod == 0) {
      String today;

      int dayCon = current.day + 1;
      if (dayCon < 10) {
        today = "0" + dayCon.toString();
      } else {
        today = dayCon.toString();
      }

      var date = DateTime.parse("${current.year}-"
          "$month-"
          "$today "
          "00:00:00");
      fromDate = formatDateReport(DateTime.now().toString());
      toDate = formatDateReport(date.toString());
      fromTime = "00:00:00";
      toTime = "23:59:00";
    } else if (_selectedperiod == 1) {
      String yesterday;

      int dayCon = current.day - 1;
      if (current.day < 10) {
        yesterday = "0" + dayCon.toString();
      } else {
        yesterday = dayCon.toString();
      }

      var start = DateTime.parse("${current.year}-"
          "${month.padLeft(2, '0')}-"
          "${yesterday.padLeft(2, '0')} "
          "00:00:00");

      var end = DateTime.parse("${current.year}-"
          "${month.padLeft(2, '0')}-"
          "${yesterday.padLeft(2, '0')} "
          "00:00:00");

      fromDate = formatDateReport(start.toString());
      toDate = formatDateReport(end.toString());
      fromTime = "00:00:00";
      toTime = "23:59:00";
    } else if (_selectedperiod == 2) {
      String sevenDay, currentDayString;
      int dayCon = current.day - current.weekday;
      int currentDay = current.day;
      if (dayCon < 10) {
        sevenDay = "0" + dayCon.abs().toString();
      } else {
        sevenDay = dayCon.toString();
      }
      if (currentDay < 10) {
        currentDayString = "0" + currentDay.toString();
      } else {
        currentDayString = currentDay.toString();
      }

      var start = DateTime.parse("${current.year}-"
          "$month-"
          "$sevenDay "
          "00:00:00");

      var end = DateTime.parse("${current.year}-"
          "$month-"
          "$currentDayString "
          "24:00:00");

      fromDate = formatDateReport(start.toString());
      toDate = formatDateReport(end.toString());
      fromTime = "00:00:00";
      toTime = "23:59:00";
    } else {
      String startMonth, endMoth;
      if (_selectedFromDate.month < 10) {
        startMonth = "0" + _selectedFromDate.month.toString();
      } else {
        startMonth = _selectedFromDate.month.toString();
      }

      if (_selectedToDate.month < 10) {
        endMoth = "0" + _selectedToDate.month.toString();
      } else {
        endMoth = _selectedToDate.month.toString();
      }

      String startHour, endHour;
      if (_selectedFromTime.hour < 10) {
        startHour = "0" + _selectedFromTime.hour.toString();
      } else {
        startHour = _selectedFromTime.hour.toString();
      }

      String startMin, endMin;
      if (_selectedFromTime.minute < 10) {
        startMin = "0" + _selectedFromTime.minute.toString();
      } else {
        startMin = _selectedFromTime.minute.toString();
      }

      if (_selectedToTime.minute < 10) {
        endMin = "0" + _selectedToTime.minute.toString();
      } else {
        endMin = _selectedToTime.minute.toString();
      }

      if (_selectedToTime.hour < 10) {
        endHour = "0" + _selectedToTime.hour.toString();
      } else {
        endHour = _selectedToTime.hour.toString();
      }

      String startDay, endDay;
      if (_selectedFromDate.day < 10) {
        if (_selectedFromDate.day == 10) {
          startDay = _selectedFromDate.day.toString();
        } else {
          startDay = "0" + _selectedFromDate.day.toString();
        }
      } else {
        startDay = _selectedFromDate.day.toString();
      }

      if (_selectedToDate.day < 10) {
        if (_selectedToDate.day == 10) {
          endDay = _selectedToDate.day.toString();
        } else {
          endDay = "0" + _selectedToDate.day.toString();
        }
      } else {
        endDay = _selectedToDate.day.toString();
      }

      var start = DateTime.parse("${_selectedFromDate.year}-"
          "$startMonth-"
          "$startDay "
          "$startHour:"
          "$startMin:"
          "00");

      var end = DateTime.parse("${_selectedToDate.year}-"
          "$endMoth-"
          "$endDay "
          "$endHour:"
          "$endMin:"
          "00");

      fromDate = formatDateReport(start.toString());
      toDate = formatDateReport(end.toString());
      fromTime = formatTimeReport(start.toString());
      toTime = formatTimeReport(end.toString());
    }

    Navigator.pop(context);
    if (heading == ('report').tr) {
      Navigator.pushNamed(context, "/reportList",
          arguments: ReportArguments(args!.device.id, fromDate, fromTime, toDate, toTime, args!.name, 0));
    } else {
      Navigator.pushNamed(context, "/playback",
          arguments: ReportArguments(args!.device.id, fromDate, fromTime, toDate, toTime, args!.name, 0));
    }
  }
}

/// Sample linear data type.
class LinearFuel {
  DateTime? time;
  int? val;

  LinearFuel({this.time, this.val});
}
