import 'dart:collection';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as ma;
import 'package:flutter/services.dart';

import 'package:flutter_expanded_tile/flutter_expanded_tile.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:gpspro/Config.dart';
import 'package:gpspro/arguments/DeviceArguments.dart';
import 'package:gpspro/arguments/ReportArguments.dart';
import 'package:gpspro/model/Device.dart';
import 'package:gpspro/model/DeviceItem.dart';
import 'package:gpspro/model/SingleDevice.dart';
import 'package:gpspro/model/bottomMenu.dart';
import 'package:gpspro/screens/CommonMethod.dart';
import 'package:gpspro/screens/dataController/DataController.dart';
import 'package:gpspro/services/APIService.dart';
import 'package:gpspro/theme/CustomColor.dart';
import 'package:gpspro/util/Util.dart';
import 'package:intl/intl.dart';
import 'package:jiffy/jiffy.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart' as m;

class DevicePage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => new _DevicePageState();
}

class _DevicePageState extends State<DevicePage> {
  TextEditingController searchCtl = new TextEditingController();
  TextEditingController _shareEmail = new TextEditingController();
  Locale? myLocale;
  DataController dataController = Get.put(DataController());

  String selectedIndex = "all";

  final Map<String, Widget> segmentMap = new LinkedHashMap();

  final TextEditingController _customCommand = new TextEditingController();
  List<String> _commands = <String>[];
  List<String> _commandsValue = <String>[];
  int _selectedCommand = 0;
  String _commandSelected = "";
  int _selectedperiod = 0;
  double _dialogHeight = 300.0;
  double _dialogCommandHeight = 150.0;

  DateTime _selectedFromDate = DateTime.now();
  DateTime _selectedToDate = DateTime.now();
  TimeOfDay _selectedFromTime = TimeOfDay.now();
  TimeOfDay _selectedToTime = TimeOfDay.now();
  List<BottomMenu> bottomMenu = [];
  final TextEditingController _name = new TextEditingController();
  SingleDevice? sd;
  String address = "Cargando...";
  Map<String, String> addressMap = HashMap();
  int expiryTime = 10;
  SharedPreferences? prefs;
  int _expandedIndex = 0;
  List<Device> devicesListGroup = [];
  List<DeviceItem> devicesList = [];
  List<DeviceItem> _searchResult = [];
  ScrollController _scrollController = ScrollController();
  bool showAdress = false;

  @override
  void initState() {
    super.initState();
    fillBottomList();
    checkPreference();
    _scrollController.addListener(_scrollListener);
  }

  void checkPreference() async {
    prefs = await SharedPreferences.getInstance();
  }

  void setLocale(locale) async {
    await Jiffy.setLocale(locale);
  }

  void fillBottomList() {
    bottomMenu.add(new BottomMenu(title: "liveTracking", img: "icons/tracking.png", tapPath: "/trackDevice"));
    bottomMenu.add(new BottomMenu(title: "info", img: "icons/car.png", tapPath: "/deviceInfo"));
    bottomMenu.add(new BottomMenu(title: "playback", img: "icons/route.png", tapPath: "playback"));
    bottomMenu.add(new BottomMenu(title: "alarmGeofence", img: "icons/fence.png", tapPath: "/geofenceList"));
    bottomMenu.add(new BottomMenu(title: "report", img: "icons/report.png", tapPath: "report"));
    bottomMenu.add(new BottomMenu(title: "savedCommand", img: "icons/command.png", tapPath: "command"));
 //   bottomMenu.add(new BottomMenu(title: "editDevice", img: "icons/edit.png", tapPath: "editDevice"));
    // bottomMenu.add(new BottomMenu(
    //     title: "history", img: "icons/history.png", tapPath: "history"));
  }

  void editDeviceDialog(BuildContext context, dynamic device) {
    Dialog simpleDialog = Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(3.0),
        ),
        child: StatefulBuilder(builder: (BuildContext context, StateSetter setState) {
          return Container(
            height: 180,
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          new Text(
                            ("reportDeviceName").tr,
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          new Container(
                            child: new TextField(
                              controller: _name,
                              decoration: new InputDecoration(labelText: ('sharedName').tr),
                            ),
                          ),
                          new Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              ElevatedButton(
                                style: ButtonStyle(
                                  backgroundColor: MaterialStateProperty.all<Color>(Colors.red), // Color de fondo
                                  foregroundColor: MaterialStateProperty.all<Color>(Colors.white), // Color del texto
                                ),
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
                                onPressed: () {
                                  updateDevice(device.id);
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

  void getEditDeviceData(deviceId) {
    showProgress(true, context);
    Map<String, String> requestBody = <String, String>{'device_id': deviceId.toString()};
    APIService.editDeviceData(requestBody).then((value) => {
          showProgress(false, context),
          sd = SingleDevice.fromJson(json.decode(value.body.replaceAll("ï»¿", ""))),
          _name.text = sd!.item!["name"],
          editDeviceDialog(context, sd!.item)
        });
  }

  void updateDevice(deviceId) {
    showProgress(true, context);
    Map<String, String> requestBody = <String, String>{
      'name': _name.text,
      'fuel_measurement_id': sd!.item!["fuel_measurement_id"].toString(),
      'device_id': deviceId.toString()
    };
    APIService.editDevice(requestBody).then((value) => {
          showProgress(false, context),
          sd = SingleDevice.fromJson(json.decode(value.body.replaceAll("ï»¿", ""))),
          Navigator.pop(context),
          editDeviceDialog(context, value),
        });
  }

  void _scrollListener() {
    print("scrolling");
    if (_scrollController.offset >= _scrollController.position.maxScrollExtent && !_scrollController.position.outOfRange) {}
  }

  @override
  @override
  Widget build(BuildContext context) {
    myLocale = Localizations.localeOf(context);

    setLocale(myLocale!.languageCode);

    segmentMap.putIfAbsent(
        "all",
        () => Text(
              ("all").tr,
              style: TextStyle(fontSize: 11),
            ));
    segmentMap.putIfAbsent(
        "green",
        () => Text(
              ("moving").tr,
              style: TextStyle(fontSize: 11),
            ));
    segmentMap.putIfAbsent(
        "yellow",
        () => Text(
              ("idle").tr,
              style: TextStyle(fontSize: 11),
            ));
    segmentMap.putIfAbsent(
        "red",
        () => Text(
              ("stopped").tr,
              style: TextStyle(fontSize: 11),
            ));
    // segmentMap.putIfAbsent(
    //     "black",
    //         () =>
    //         Text(
    //           ("offline"),
    //           style: TextStyle(fontSize: 11),
    //         ));

    onSearchTextChanged(String text) async {
      _searchResult.clear();

      if (text.toLowerCase().isEmpty) {
        setState(() {});
        return;
      }

      devicesList.forEach((device) {
        if (device.name!.toLowerCase().contains(text.toLowerCase())) {
          _searchResult.add(device);
        }
      });
      setState(() {});
    }

    deviceListFilter(String filterVal) async {
      _searchResult.clear();

      if (filterVal == "all") {
        setState(() {});
        return;
      }

      devicesList.forEach((element) {
        if (element.iconColor!.contains(filterVal)) {
          if (element.iconColor == filterVal) {
            _searchResult.add(element);
          }
        }
      });

      setState(() {});
    }

    deviceAssignAddress(int? deviceId, dynamic lat, dynamic lng) async {
      print('ADDRESS MAP $addressMap $deviceId $lat $lng');
      print('ADDRESS ID: $deviceId $lat $lng');
      final id = deviceId?.toString() ?? '0';

      if (lat != null && lng != null && lat != 0 && lng != 0) {
        print('ADDRESS CARGANDO: $deviceId $lat $lng');

        addressMap[id] = '...Cargando dirección';
        setState(() {});
        APIService.getGeocoder(lat, lng).then((value) {
          print('ADDRESS RESULT: $deviceId ${value.body}');
          addressMap[id] = value.body;
          setState(() {});
        }).catchError((onError) {
          print('ADDRESS ERROR: $onError');

          addressMap[id] = 'Dirección no encontrada';
          setState(() {});
        });
        return;
      }
      addressMap[id] = 'No existe dirección asignada';

      setState(() {});
    }

    return Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.white,
          title: Text(
            ('Flotas y unidades'),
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
        body: GetX<DataController>(
            init: DataController(),
            builder: (controller) {
              devicesListGroup = controller.devices;
              devicesList = controller.onlyDevices;

              return new Column(children: <Widget>[
                Container(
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
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: searchCtl,
                          decoration: InputDecoration(
                            hintText: ('search').tr,
                            hintStyle: TextStyle(color: Colors.grey[400]),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                            prefixIcon: m.Icon(Icons.search_rounded, color: Colors.grey[400]),
                          ),
                          onChanged: onSearchTextChanged,
                        ),
                      ),
                      Container(
                        margin: EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: Color(0xFF1976D2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: IconButton(
                          onPressed: () {
                            Navigator.pushNamed(context, "/addDevice");
                          },
                          icon: m.Icon(Icons.add_rounded, color: Colors.white),
                          iconSize: 24,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 8),
                Container(
                  margin: EdgeInsets.symmetric(horizontal: 16),
                  padding: EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildFilterButton("all", ("all").tr, selectedIndex),
                      ),
                      SizedBox(width: 4),
                      Expanded(
                        child: _buildFilterButton("green", ("moving").tr, selectedIndex),
                      ),
                      SizedBox(width: 4),
                      Expanded(
                        child: _buildFilterButton("yellow", ("idle").tr, selectedIndex),
                      ),
                      SizedBox(width: 4),
                      Expanded(
                        child: _buildFilterButton("red", ("stopped").tr, selectedIndex),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 8),
                _searchResult.length != 0 || searchCtl.text.isNotEmpty
                    ? new Expanded(
                        child: new ListView.builder(
                        itemCount: _searchResult.length,
                        itemBuilder: (context, index) {
                          final device = _searchResult[index];
                          return deviceCard(device, context, deviceAssignAddress);
                        },
                      ))
                    : selectedIndex == "all"
                        ? devicesListGroup.isNotEmpty
                            ? Container(
                                height: devicesListGroup.length == 1
                                    ? MediaQuery.of(context).size.height / 1.33
                                    : MediaQuery.of(context).size.height / 1.4,
                                child: Align(
                                    alignment: Alignment.topCenter, // Align to the top center of the parent
                                    child: ExpandedTileList.builder(
                                      itemCount: devicesListGroup.length,
                                      maxOpened: 1,
                                      itemBuilder: (context, index, controller) {
                                        final device = devicesListGroup[index];

                                        return ExpandedTile(
                                          theme: ExpandedTileThemeData(
                                            headerColor: CustomColor.primaryColor.withOpacity(0.5),
                                            headerRadius: 15.0,
                                            //    headerPadding: EdgeInsets.only(top:10.0, bottom: 5),
                                            headerSplashColor: Colors.red,

                                            contentBackgroundColor: Colors.white,
                                            //      contentPadding: EdgeInsets.all(10.0),
                                            contentRadius: 12.0,
                                          ),
                                          controller: index == 2 ? controller.copyWith(isExpanded: true) : controller,
                                          title: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "${device.title}",
                                                style: const TextStyle(fontWeight: FontWeight.bold),
                                              ),
                                              Container(
                                                  decoration: BoxDecoration(
                                                      color: CustomColor.primaryColor, borderRadius: BorderRadius.circular(100)
                                                      //more than 50% of width makes circle
                                                      ),
                                                  padding: EdgeInsets.all(10),
                                                  child: Text(
                                                    device.items!.length.toString(),
                                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                                  ))
                                            ],
                                          ),
                                          content: Container(
                                              height: device.items!.length * MediaQuery.of(context).size.height / 3.0,
                                              child: ListView.builder(
                                                  shrinkWrap: true,
                                                  physics: NeverScrollableScrollPhysics(),
                                                  itemCount: device.items!.length,
                                                  scrollDirection: Axis.vertical,
                                                  itemBuilder: (context, index) {
                                                    final d = device.items![index];
                                                    return deviceCard(d, context, deviceAssignAddress);
                                                  })),
                                          onTap: () {
                                            debugPrint("tapped!!");
                                          },
                                          onLongTap: () {
                                            debugPrint("looooooooooong tapped!!");
                                          },
                                        );
                                      },
                                    )))
                            : Container()
                        : Expanded(
                            child: new ListView.builder(
                                itemCount: 0,
                                itemBuilder: (context, index) {
                                  return Text(("noDeviceFound").tr);
                                }))
              ]);
            }));
  }

  Widget deviceGroupCard(Device device, BuildContext context, index, deviceAssignAddress) {
    int currentLength = 0;

    final int increment = 10;
    bool isLoading = false;

    return ExpansionPanelList(
      expansionCallback: (int panelIndex, bool isExpanded) {
        print(index);
        setState(() {
          _expandedIndex = !isExpanded ? -1 : index;
        });
        //_onPanelTapped(index, isExpanded);
      },
      children: [
        ExpansionPanel(
          headerBuilder: (context, isExpanded) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                    padding: EdgeInsets.only(left: 20),
                    height: 20,
                    child: Text(
                      device.title.toString(),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    )),
                Container(
                    decoration: BoxDecoration(color: CustomColor.primaryColor, borderRadius: BorderRadius.circular(100)
                        //more than 50% of width makes circle
                        ),
                    padding: EdgeInsets.all(10),
                    child: Text(
                      device.items!.length.toString(),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                    ))
              ],
            );
          },
          body: ListView.builder(
              shrinkWrap: true,
              controller: _scrollController,
              itemCount: device.items!.length,
              physics: NeverScrollableScrollPhysics(),
              scrollDirection: Axis.vertical,
              itemBuilder: (context, index) {
                final d = device.items![index];
                return deviceCard(d, context, deviceAssignAddress);
              }),
          // body: Column(
          //   children: [
          //     for(var item in device.items!)
          //       deviceCard(item, context)
          //   ],
          // ),
          isExpanded: _expandedIndex == index,
          canTapOnHeader: true,
        ),
      ],
    );
  }

  Widget _buildFilterButton(String value, String label, String selectedValue) {
    bool isSelected = value == selectedValue;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedIndex = value;
          deviceListFilter(value);
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Color(0xFF1976D2) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey[700],
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  deviceListFilter(String filterVal) async {
    _searchResult.clear();

    if (filterVal == "all") {
      setState(() {});
      return;
    }

    devicesList.forEach((element) {
      if (element.iconColor!.contains(filterVal)) {
        if (element.iconColor == filterVal) {
          _searchResult.add(element);
        }
      }
    });

    setState(() {});
  }

  Widget deviceCard(DeviceItem device, BuildContext context, Function deviceAssignAddress) {
    Color color;

    var battery = "0";
    String ignition, door, gps = ('disconnected').tr;

    String movingColor = device.iconColors!.moving!;
    String stopped = device.iconColors!.stopped!;
    String offlineColor = device.iconColors!.offline!;
    String engine = device.iconColors!.engine!;

    if (movingColor == device.iconColor) {
      color = Colors.green;
      gps = ('connected').tr;
    } else if (engine == device.iconColor) {
      color = Colors.yellow;
      gps = ('connected').tr;
    } else if (stopped == device.iconColor) {
      color = Colors.red;
      gps = ('connected').tr;
    } else if (offlineColor == device.iconColor) {
      color = Colors.red;
      gps = ('disconnected').tr;
    } else {
      color = Colors.black;
      gps = ('disconnected').tr;
    }

    String iconArrow = "assets/images/arrow-red.png";
    bool arrow = false;

    if (device.iconType == "arrow") {
      arrow = true;
    } else {
      arrow = false;
    }

    if (movingColor == device.iconColor) {
      iconArrow = "assets/images/arrow-green.png";
    } else if (stopped == device.iconColor) {
      iconArrow = "assets/images/arrow-yellow.png";
    } else if (offlineColor == device.iconColor) {
      iconArrow = "assets/images/arrow-red.png";
    } else if (engine == device.iconColor) {
      iconArrow = "assets/images/arrow-yellow.png";
    } else {
      iconArrow = "assets/images/arrow-red.png";
    }

    if (device.sensors != null) {
      device.sensors!.forEach((sensor) {
        if (sensor['type'] == "battery") {
          if (sensor['val'] != null) {
            battery = sensor['val'].toString();
          }
        }
        if (sensor['type'] == "acc") {
          ignition = sensor['value'].toString();
        }
        if (sensor['type'] == "door") {
          door = sensor['value'].toString();
        }
      });
    }

    final id = device.id?.toString() ?? '0';

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            FocusScope.of(context).unfocus();
            onSheetShowContents(context, device);
          },
          child: Container(
            padding: EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    // Barra lateral de color de estado
                    Container(
                      width: 4,
                      height: 70,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    SizedBox(width: 10),
                    // Icono del vehículo
                    Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: arrow
                            ? Image.asset(iconArrow, width: 28, height: 28)
                            : CachedNetworkImage(
                                progressIndicatorBuilder: (context, url, progress) => Center(
                                  child: CircularProgressIndicator(
                                    value: progress.progress,
                                    strokeWidth: 2,
                                  ),
                                ),
                                key: Key("$SERVER_URL/" + device.icon!.path!),
                                imageUrl: "$SERVER_URL/" + device.icon!.path!,
                                width: 28,
                                height: 28,
                              ),
                      ),
                    ),
                    SizedBox(width: 10),
                    // Información del dispositivo
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            device.name!,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 4),
                          Row(
                            children: [
                              m.Icon(Icons.access_time_rounded, size: 14, color: Colors.grey[600]),
                              SizedBox(width: 4),
                              Text(
                                device.time!,
                                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                              ),
                            ],
                          ),
                          SizedBox(height: 2),
                          Row(
                            children: [
                              m.Icon(Icons.timer_rounded, size: 14, color: Colors.grey[600]),
                              SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  device.stopDuration!,
                                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 2),
                          Row(
                            children: [
                              m.Icon(Icons.route_rounded, size: 14, color: Colors.grey[600]),
                              SizedBox(width: 4),
                              Text(
                                Util.convertDistance(double.parse(device.totalDistance.toString())),
                                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                              ),
                            ],
                          ),
                          SizedBox(height: 4),
                          // Dirección
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              m.Icon(Icons.location_on_outlined, size: 14, color: color),
                              SizedBox(width: 4),
                              Expanded(
                                child: addressMap[id] != null
                                    ? GestureDetector(
                                        onTap: () {
                                          deviceAssignAddress(device.id, device.lat, device.lng);
                                        },
                                        child: Text(
                                          '${addressMap[id]}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                          textAlign: TextAlign.left,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      )
                                    : GestureDetector(
                                        onTap: () {
                                          deviceAssignAddress(device.id, device.lat, device.lng);
                                        },
                                        child: Text(
                                          "Mostrar dirección",
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.blue,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          textAlign: TextAlign.left,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8),
                    // Velocidad
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            device.speed.toString(),
                            style: TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                          Text(
                            device.distanceUnitHour!,
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                // Sensores
                if (device.sensors != null && device.sensors!.isNotEmpty)
                  Container(
                    margin: EdgeInsets.only(top: 8),
                    padding: EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: Colors.grey[200]!, width: 1),
                      ),
                    ),
                    child: sensorView(device, color),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget sensorView(dynamic device, Color color) {
    double width = MediaQuery.of(context).size.width;
    double fontWidth = MediaQuery.of(context).size.aspectRatio;
    double iconWidth = 22;
    List<Widget> sensors = [];

    try {
      if (device.sensors.isNotEmpty) {
        device.sensors.forEach((sensor) {
          if (sensor['value'] != null) {
            sensors.add(Container(
                margin: EdgeInsets.all(3),
                padding: EdgeInsets.only(left: 2, right: 2),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.center, children: <Widget>[
                  Image.asset(
                    "assets/images/sensors/" + sensor['type'] + ".png",
                    errorBuilder: (BuildContext context, Object exception, StackTrace? stackTrace) {
                      return m.Icon(
                        Icons.sensors,
                        size: iconWidth,
                        color: Colors.grey[600],
                      );
                    },
                    width: iconWidth,
                    height: iconWidth,
                  ),
                  SizedBox(width: 4),
                  Text(sensor["name"] + ": ", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  Text(
                    sensor['value'],
                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                  )
                ])));
          }
        });
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(mainAxisAlignment: MainAxisAlignment.start, children: sensors))
        ]);
      } else {
        sensors.add(Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Image.asset(
              "assets/images/sensors/engine-off.png",
              width: iconWidth,
              height: iconWidth,
              errorBuilder: (BuildContext context, Object exception, StackTrace? stackTrace) {
                return Image.asset(
                  "assets/images/sensors/logical.png",
                  width: iconWidth,
                  height: iconWidth,
                );
              },
            ),
            m.Icon(
              Icons.vpn_key,
              color: Colors.grey,
              size: 22,
            ),
            m.Icon(
              Icons.battery_charging_full_sharp,
              color: Colors.grey,
              size: 22,
            ),
            m.Icon(
              Icons.wifi,
              color: Colors.grey,
              size: 22,
            ),
            m.Icon(
              Icons.battery_4_bar_rounded,
              color: Colors.grey,
              size: 22,
            ),
          ],
        ));
        return Container(
            padding: EdgeInsets.all(5),
            width: MediaQuery.of(context).size.width * 100,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SingleChildScrollView(
                  scrollDirection: Axis.horizontal, child: Row(mainAxisAlignment: MainAxisAlignment.start, children: sensors))
            ]));
      }
    } catch (e) {
      sensors.add(Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Image.asset(
            "assets/images/sensors/engine-off.png",
            width: iconWidth,
            height: iconWidth,
            errorBuilder: (BuildContext context, Object exception, StackTrace? stackTrace) {
              return Image.asset(
                "assets/images/sensors/logical.png",
                width: iconWidth,
                height: iconWidth,
              );
            },
          ),
          m.Icon(
            Icons.vpn_key,
            color: Colors.grey,
            size: 22,
          ),
          m.Icon(
            Icons.battery_charging_full_sharp,
            color: Colors.grey,
            size: 22,
          ),
          m.Icon(
            Icons.wifi,
            color: Colors.grey,
            size: 22,
          ),
          m.Icon(
            Icons.battery_4_bar_rounded,
            color: Colors.grey,
            size: 22,
          ),
        ],
      ));
      return Container(
          padding: EdgeInsets.all(5),
          width: MediaQuery.of(context).size.width * 100,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.start, children: [
            SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(mainAxisAlignment: MainAxisAlignment.start, crossAxisAlignment: CrossAxisAlignment.start, children: sensors))
          ]));
    }
  }

  Widget addressLoad(String lat, lng) {
    return FutureBuilder<String>(
        future: APIService.getGeocoderAddress(lat, lng),
        builder: (context, AsyncSnapshot<String> snapshot) {
          if (snapshot.hasData) {
            return Container(
                height: 40,
                child: Text(
                  snapshot.data!.replaceAll('"', ''),
                  style: TextStyle(color: Colors.black, fontSize: 11),
                ));
          } else {
            return CircularProgressIndicator();
          }
        });
  }

  void onSheetShowContents(BuildContext context, dynamic device) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.45,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: bottomSheetContent(device),
      ),
    );
  }

  void showShareDialog(BuildContext context, dynamic device) {
    Dialog simpleDialog = Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.0),
      ),
      child: StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return Container(
            constraints: BoxConstraints(maxHeight: 520.0),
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
                    color: CustomColor.primaryColor.withOpacity(0.1),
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
                          color: CustomColor.primaryColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: m.Icon(
                          Icons.share_rounded,
                          color: CustomColor.primaryColor,
                          size: 24,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Compartir',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Selecciona la duración',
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
                          _buildDeviceShareRadioOption(context, setState, 0, "1 Hora", Icons.schedule_rounded, 60),
                          SizedBox(height: 6),
                          _buildDeviceShareRadioOption(context, setState, 1, "6 Horas", Icons.schedule_rounded, 360),
                          SizedBox(height: 6),
                          _buildDeviceShareRadioOption(context, setState, 2, "12 Horas", Icons.access_time_rounded, 720),
                          SizedBox(height: 6),
                          _buildDeviceShareRadioOption(context, setState, 3, "24 Horas", Icons.access_time_rounded, 1440),
                          SizedBox(height: 6),
                          _buildDeviceShareRadioOption(context, setState, 4, "48 Horas", Icons.access_time_filled_rounded, 2880),
                          SizedBox(height: 6),
                          _buildDeviceShareRadioOption(context, setState, 5, "72 Horas", Icons.access_time_filled_rounded, 4320),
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
                            backgroundColor: CustomColor.primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            shareLink(device);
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
        },
      ),
    );
    showDialog(context: context, builder: (BuildContext context) => simpleDialog);
  }

  Widget _buildDeviceShareRadioOption(BuildContext context, StateSetter setState, int value, String label, IconData icon, int time) {
    bool isSelected = _selectedperiod == value;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedperiod = value;
          expiryTime = time;
        });
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? CustomColor.primaryColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? CustomColor.primaryColor : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isSelected ? CustomColor.primaryColor.withOpacity(0.2) : Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: m.Icon(
                icon,
                color: isSelected ? CustomColor.primaryColor : Colors.grey[600],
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
                  color: isSelected ? CustomColor.primaryColor : Colors.black87,
                ),
              ),
            ),
            Radio<int>(
              value: value,
              groupValue: _selectedperiod,
              onChanged: (int? newValue) {
                setState(() {
                  _selectedperiod = newValue!;
                  expiryTime = time;
                });
              },
              activeColor: CustomColor.primaryColor,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }

  void shareLink(dynamic device) {
    DateTime currentDateTime = DateTime.now();
    Duration durationToAdd = Duration(minutes: expiryTime);
    DateTime newDateTime = currentDateTime.add(durationToAdd);
    APIService.generateShare(device.id.toString(), DateFormat('yyyy-MM-dd HH:mm:ss').format(newDateTime).toString(), device.name)
        .then((value) => {
              Share.share(
                  "Compartimos con usted el acceso en tiempo real a la ubicacion de la unidad : ${value.name}. Para acceder a la posicion, ingrese a \n $SERVER_URL/sharing/${value.hash}",
                  subject: "Acceso compartido de : ${value.name}")
            });
  }

  Widget bottomSheetContent(dynamic device) {
    return SafeArea(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          SizedBox(height: 12),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Container(
            alignment: Alignment.topLeft,
            padding: EdgeInsets.fromLTRB(20, 16, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        device.name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Selecciona una opción',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: Color(0xFF1976D2).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: IconButton(
                    icon: m.Icon(Icons.share_rounded, color: Color(0xFF1976D2)),
                    onPressed: () {
                      showShareDialog(context, device);
                    },
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1),
          SizedBox(height: 12),
          Flexible(child: bottomButton(device)),
        ],
      ),
    );
  }

  Widget bottomButton(dynamic device) {
    // Define menu items with modern styling
    final menuItems = [
      {
        'icon': Icons.location_on_rounded,
        'color': Color(0xFFE53935),
        'label': 'liveTracking',
        'route': '/trackDevice',
      },
      {
        'icon': Icons.info_rounded,
        'color': Color(0xFF1976D2),
        'label': 'info',
        'route': '/deviceInfo',
      },
      {
        'icon': Icons.play_circle_rounded,
        'color': Color(0xFF43A047),
        'label': 'playback',
        'route': 'playback',
      },
      {
        'icon': Icons.layers_rounded,
        'color': Color(0xFF8E24AA),
        'label': 'geofence',
        'route': '/geofenceList',
      },
      {
        'icon': Icons.description_rounded,
        'color': Color(0xFFFB8C00),
        'label': 'report',
        'route': 'report',
      },
      {
        'icon': Icons.settings_remote_rounded,
        'color': Color(0xFF00897B),
        'label': 'savedCommand',
        'route': 'command',
      },
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: GridView.builder(
        shrinkWrap: true,
        physics: NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 1.0,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemCount: menuItems.length,
        itemBuilder: (context, index) {
          final item = menuItems[index];
          return InkWell(
            onTap: () {
              FocusScope.of(context).unfocus();
              if (item['route'] == '/trackDevice') {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/trackDevice', arguments: DeviceArguments(device.id, device.name, device));
              } else if (item['route'] == '/deviceInfo') {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/deviceInfo', arguments: DeviceArguments(device.id, device.name, device));
              } else if (item['route'] == 'playback') {
                showReportDialog(context, 'playback', device);
              } else if (item['route'] == '/geofenceList') {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/geofenceList', arguments: ReportArguments(device.id, "", "", "", "", "", 0));
              } else if (item['route'] == 'report') {
                showReportDialog(context, 'report', device);
              } else if (item['route'] == 'command') {
                showSavedCommandDialog(context, device);
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: (item['color'] as Color).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: m.Icon(
                      item['icon'] as IconData,
                      color: item['color'] as Color,
                      size: 26,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    (item['label'] as String).tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black87,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void showReportDialog(BuildContext context, String heading, dynamic device) {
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
                        child: m.Icon(
                          heading == 'playback' ? Icons.play_circle_rounded : Icons.description_rounded,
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
                              heading == 'playback' ? ('playback').tr : ('report').tr,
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
                            Navigator.of(context).pop();
                            showReport(heading, device);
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
              child: m.Icon(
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
          m.Icon(icon, size: 16),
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

  void showSavedCommandDialog(BuildContext context, dynamic device) {
    _commands.clear();
    _commandsValue.clear();
    Dialog simpleDialog = Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: StatefulBuilder(builder: (BuildContext context, StateSetter setState) {
          Iterable list;
          APIService.getSavedCommands(device.id.toString()).then((value) => {
                {
                  list = json.decode(value!.body),
                  if (_commands.length == 0)
                    {
                      list.forEach((element) {
                        _commands.add(element["title"]);
                        _commandsValue.add(element["type"]);
                      }),
                      setState(() {}),
                    }
                }
              });

          return Container(
            constraints: BoxConstraints(
              maxHeight: _dialogCommandHeight > 280 ? _dialogCommandHeight : 280,
              minHeight: 280,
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
                        child: m.Icon(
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
                      padding: EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // Dropdown selector
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: _commands.length > 0
                                ? DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      isExpanded: true,
                                      hint: Row(
                                        children: [
                                          m.Icon(Icons.list_rounded, size: 20, color: Colors.grey[600]),
                                          SizedBox(width: 8),
                                          Text(
                                            ('select_command').tr,
                                            style: TextStyle(color: Colors.grey[600], fontSize: 14),
                                          ),
                                        ],
                                      ),
                                      value: _commands[_selectedCommand],
                                      icon: m.Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF00897B)),
                                      items: _commands.map((String value) {
                                        return DropdownMenuItem<String>(
                                          value: value,
                                          child: Row(
                                            children: [
                                              m.Icon(
                                                Icons.flash_on_rounded,
                                                size: 18,
                                                color: Color(0xFF00897B),
                                              ),
                                              SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  value,
                                                  style: TextStyle(fontSize: 14, color: Colors.black87),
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
                                          if (value == ('commandCustom').tr) {
                                            _dialogCommandHeight = 380.0;
                                          } else {
                                            _dialogCommandHeight = 300.0;
                                          }
                                          _commandSelected = value!;
                                          _selectedCommand = _commands.indexOf(value);
                                        });
                                      },
                                    ),
                                  )
                                : Center(
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(vertical: 20),
                                      child: CircularProgressIndicator(
                                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00897B)),
                                      ),
                                    ),
                                  ),
                          ),
                          
                          // Custom command input
                          if (_commandSelected == ('commandCustom').tr) ...[
                            SizedBox(height: 16),
                            Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.grey[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey[200]!),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      m.Icon(
                                        Icons.edit_rounded,
                                        size: 18,
                                        color: Colors.grey[700],
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        ('commandCustom').tr,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 12),
                                  TextField(
                                    controller: _customCommand,
                                    decoration: InputDecoration(
                                      hintText: ('commandCustom').tr,
                                      hintStyle: TextStyle(fontSize: 14, color: Colors.grey[400]),
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide(color: Colors.grey[300]!),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide(color: Colors.grey[300]!),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide(color: Color(0xFF00897B), width: 2),
                                      ),
                                    ),
                                    style: TextStyle(fontSize: 14),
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
                            Navigator.of(context).pop();
                            sendCommand(device);
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              m.Icon(Icons.send_rounded, size: 18),
                              SizedBox(width: 6),
                              Text(
                                ('commandSend').tr,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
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

  void sendCommand(dynamic device) {
    Map<String, String> requestBody;
    if (_commandSelected == ('commandCustom').tr) {
      requestBody = <String, String>{
        'id': "",
        'device_id': device['id'].toString(),
        'type': _commandsValue[_selectedCommand],
        'data': _customCommand.text
      };
    } else {
      requestBody = <String, String>{'id': "", 'device_id': device!.id.toString(), 'type': _commandsValue[_selectedCommand]};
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

  void showReport(String heading, dynamic device) {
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
      if (current.day < 10) {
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
          "24:00:00");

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
    if (heading == ('report')) {
      Navigator.pushNamed(
        context,
        "/reportList",
        arguments: ReportArguments(
          device.id,
          fromDate,
          fromTime,
          toDate,
          toTime,
          device.name,
          0,
        ),
      );
    } else if (heading == 'history') {
      Navigator.pushNamed(context, "/historyRoute",
          arguments: ReportArguments(device.id, fromDate, fromTime, toDate, toTime, device.name, 0));
    } else {
      Navigator.pushNamed(context, "/playback", arguments: ReportArguments(device.id, fromDate, fromTime, toDate, toTime, device.name, 0));
    }
  }

  String getAddress(deviceId, lat, lng) {
    if (lat != null) {
      print('DEVICE ID: $deviceId' + ' LAT: $lat' + ' LNG: $lng');
      print('MAP: $addressMap');
      APIService.getGeocoder(lat, lng).then((value) => {
            address = value.body,
            addressMap.putIfAbsent(deviceId.toString(), () => address),
          });
    } else {
      address = "Dirección no encontrada";
    }
    return address;
  }
}
