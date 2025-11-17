import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' show cos, sqrt, asin;
import 'dart:typed_data';
import 'dart:ui';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_expanded_tile/flutter_expanded_tile.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_location_marker/flutter_map_location_marker.dart';
import 'package:flutter_map_marker_popup/flutter_map_marker_popup.dart';
import 'package:flutter_map_supercluster/flutter_map_supercluster.dart';
import 'package:flutter_phoenix/flutter_phoenix.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:gpspro/Config.dart';
import 'package:gpspro/arguments/DeviceArguments.dart';
import 'package:gpspro/arguments/ReportArguments.dart';
import 'package:gpspro/model/Device.dart';
import 'package:gpspro/model/DeviceItem.dart' hide Icon;
import 'package:gpspro/model/GeofenceModel.dart';
import 'package:gpspro/preference.dart';
import 'package:gpspro/screens/CommonMethod.dart';
import 'package:gpspro/screens/dataController/DataController.dart';
import 'package:gpspro/services/APIService.dart';
import 'package:gpspro/theme/CustomColor.dart';
import 'package:gpspro/util/custom_circle_layer.dart';
import 'package:gpspro/util/fontello_icons.dart';
import 'package:gpspro/util/hexColor.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sliding_up_panel/sliding_up_panel.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/material.dart' as m;

class MapPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => new _MapPageState();
}

class _MapPageState extends State<MapPage> with TickerProviderStateMixin {
  GlobalKey<ScaffoldState> _drawerKey = GlobalKey();
  TextEditingController _searchController = new TextEditingController();

  List<Marker> _markers = [];

  bool _trafficEnabled = false;
  int _selectedDeviceId = 0;
  bool deviceSelected = false;
  DeviceItem? device;
  late SharedPreferences prefs;

  Color _trafficBackgroundButtonColor = CustomColor.secondaryColor;
  Color _trafficForegroundButtonColor = CustomColor.primaryColor;

  List<String> _commands = <String>[];
  List<String> _commandsValue = <String>[];
  int _selectedCommand = 0;
  double _dialogHeight = 300.0;

  String _commandSelected = "";
  double _dialogCommandHeight = 150.0;
  final TextEditingController _customCommand = new TextEditingController();

  int _selectedperiod = 0;

  DateTime _selectedFromDate = DateTime.now();
  DateTime _selectedToDate = DateTime.now();
  TimeOfDay _selectedFromTime = TimeOfDay.now();
  TimeOfDay _selectedToTime = TimeOfDay.now();
  int expiryTime = 10;
  //String mayLayer= "https://mt0.google.com/vt/lyrs=m&hl=en&x={x}&y={y}&z={z}&s=Ga";
  String mayLayer = "https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}";

  List<Choice> menuChoices = [];
  List<Choice> choices = [];
  int _expandedIndex = -1;

  int moving = 0, idle = 0, stop = 0, offline = 0;
  double pinPillPosition = -200;
  String address = "Loading...";
  PanelController _pc = new PanelController();
  SuperclusterImmutableController superclusterImmutableController = SuperclusterImmutableController();
  bool clusteringEnabled = true;

  late Choice _selectedChoice; // The app's "state".

  List<Device> devicesListGroup = [];
  bool isTextEnabled = true;

  int tabIndex = 0;

  var latLng;
  double currentZoom = 14.0;
  List<DeviceItem> devicesList = [];
  List<dynamic> _searchResult = [];
  String selectedIndex = "all";

  bool first = true;
  bool streetView = false;
  double slidingPanelHeight = 0;
  late final MapController _mapController;
  DataController dataController = Get.put(DataController());
  List<LatLng> latlngList = [];
  List<LatLng> polylineCoordinates = [];
  bool geofenceEnabled = false;
  // Set<Circle> _circles = Set<CircleMarker>();
  List<Geofence> fenceList = [];
  List<CustomCircleMarker> _circles = [];
  List<Polyline> polylines = [];
  List<Polygon> polygons = [];
  late StreamController<double?> _followCurrentLocationStreamController;
  Timer? _timer1;
  Timer? _timer2;
  String filter = "all";
  bool isLoading = true;

  @override
  initState() {
    _mapController = MapController();
    checkPreference();
    super.initState();
    _followCurrentLocationStreamController = StreamController<double?>();
  }

  void checkPreference() async {
    prefs = await SharedPreferences.getInstance();
    // initialize clusteringEnabled from prefs (0.0 -> disabled)
    double? clusteringValue = prefs.getDouble(CLUSTERING);
    if (clusteringValue == null) {
      // default behavior: enabled
      clusteringValue = 17.0;
      await prefs.setDouble(CLUSTERING, clusteringValue);
    }

    // Update state so the UI reflects the preference immediately
    setState(() {
      clusteringEnabled = clusteringValue != 0.0;
    });

    getFences();
    if (PREF_MAP_TYPE == "1") {
      mayLayer = "https://tile.openstreetmap.org/{z}/{x}/{y}.png";
    } else if (PREF_MAP_TYPE == "2") {
      mayLayer = "https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}";
    } else if (PREF_MAP_TYPE == "3") {
      mayLayer = "http://mt0.google.com/vt/lyrs=y&hl=en&x={x}&y={y}&z={z}";
    } else if (PREF_MAP_TYPE == "4") {
      mayLayer = "http://mt0.google.com/vt/lyrs=s&hl=en&x={x}&y={y}&z={z}";
    }
  }

  void getFences() async {
    APIService.getGeoFences().then((value) => {
          // _timer.cancel(),
          if (value != null)
            {
              fenceList = value,
              if (value.isNotEmpty)
                {
                  value.forEach((element) {
                    if (element.type == "circle") {
                      setState(() {
                        try {
                          _circles.add(
                            CustomCircleMarker(
                              element.name ?? "",
                              useRadiusInMeter: true,
                              radius: double.parse(element.radius.toString()),
                              color: HexColor.fromHex(element.polygon_color!).withOpacity(0.5),
                              borderStrokeWidth: 4,
                              borderColor: HexColor.fromHex(
                                element.polygon_color!,
                              ),
                              point: LatLng(
                                double.parse(element.center["lat"]),
                                double.parse(element.center["lng"]),
                              ),
                            ),
                            // CircleMarker(
                            //   radius: double.parse(element.radius.toString()),
                            //   point: LatLng(
                            //     double.parse(element.center["lat"]),
                            //     double.parse(element.center["lng"]),
                            //   ),
                            //   color: HexColor.fromHex(element.polygon_color!).withOpacity(0.5),
                            //   borderStrokeWidth: 4,
                            //   // label: element.name,
                            //   // isFilled: true,
                            //   borderColor: HexColor.fromHex(
                            //     element.polygon_color!,
                            //   ),
                            //   //  labelPlacement: PolygonLabelPlacement.polylabel,
                            // ),
                          );
                        } catch (e) {}
                      });
                    }
                    if (element.type == "polygon") {
                      List<LatLng> polylineCoordinatesGeoFences = [];
                      if (element.coordinates == "[]") {
                        polylineCoordinatesGeoFences.add(
                          LatLng(
                            double.parse(element.center["lng"]),
                            double.parse(element.center["lat"]),
                          ),
                        );
                      } else {
                        json.decode(element.coordinates).forEach((element) {
                          polylineCoordinatesGeoFences.add(LatLng(element["lat"], element["lng"]));
                        });
                      }
                      setState(() {
                        polygons.add(
                          Polygon(
                            points: polylineCoordinatesGeoFences,
                            color: HexColor.fromHex(element.polygon_color!).withOpacity(0.5),
                            borderStrokeWidth: 4,
                            label: element.name,
                            isFilled: true,
                            borderColor: HexColor.fromHex(
                              element.polygon_color!,
                            ),
                            labelPlacement: PolygonLabelPlacement.polylabel,
                          ),
                        );
                      });
                    }
                  }),
                  setState(() {
                    isLoading = false;
                  }),
                },
            }
          else
            {
              setState(() {
                isLoading = false;
              }),
              //setState(() {}),
            },
        });
  }

  @override
  void dispose() {
    if (_timer1 != null) {
      _timer1!.cancel();
    }
    if (_timer2 != null) {
      _timer2!.cancel();
    }
    super.dispose();
  }

  void addMarker(DataController dataController) {
    dataController.onlyDevices.forEach((element) async {
      if (element.deviceData!.active.toString() == "1") {
        var iconPath = "$SERVER_URL/" + element.icon!.path!;
        latlngList.add(LatLng(double.parse(element.lat.toString()), double.parse(element.lng.toString())));

        double rotation = 0;

        bool arrow = false;

        if (element.iconType == "icon") {
          rotation = 0;
        } else if (element.iconType == "rotating") {
          rotation = double.parse(element.course.toString());
        } else if (element.iconType == "arrow") {
          arrow = true;
          rotation = double.parse(element.course.toString());
        } else {
          rotation = double.parse(element.course.toString());
        }

        String iconArrow = "assets/images/arrow-red.png";

        String movingColor = element.iconColors!.moving!;
        String stopped = element.iconColors!.stopped!;
        String offlineColor = element.iconColors!.offline!;
        String engine = element.iconColors!.engine!;

        if (movingColor == element.iconColor) {
          moving++;
          iconArrow = "assets/images/arrow-green.png";
        } else if (engine == element.iconColor) {
          idle++;
          iconArrow = "assets/images/arrow-yellow.png";
        } else if (stopped == element.iconColor) {
          stop++;
          iconArrow = "assets/images/arrow-yellow.png";
        } else if (offlineColor == element.iconColor) {
          stop++;
          iconArrow = "assets/images/arrow-red.png";
        } else {
          stop++;
          iconArrow = "assets/images/arrow-red.png";
        }

        _markers.add(Marker(
          width: 100.0,
          height: 65.0,
          key: Key(element.id.toString()),
          point: LatLng(double.parse(element.lat.toString()), double.parse(element.lng.toString())),
          child: GestureDetector(
            onTap: () {
              _selectedDeviceId = element.id!;
              device = element;
              slidingPanelHeight = 130;
              streetView = true;
              polylineCoordinates.clear();
              element.tail!.forEach((tail) {
                polylineCoordinates.add(LatLng(double.parse(tail.lat.toString()), double.parse(tail.lng.toString())));
              });
              pinPillPosition = 30;
              streetView = true;
              _animatedMapMove(LatLng(double.parse(element.lat.toString()), double.parse(element.lng.toString())), 16);
              //updateMarkerInfo(value.deviceId!, iconPath);
              polylineCoordinates.clear();
              element.tail!.forEach((tail) {
                polylineCoordinates.add(LatLng(double.parse(tail.lat.toString()), double.parse(tail.lng.toString())));
              });
              polylines.add(Polyline(points: polylineCoordinates, color: Colors.blue, strokeWidth: 4));
              setState(() {});
            },
            child: Container(
                width: 90,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 90,
                          padding: EdgeInsets.all(5),
                          decoration: BoxDecoration(color: CustomColor.primaryColor, borderRadius: BorderRadius.circular(5)),
                          child: Text(
                            element.name!,
                            style: TextStyle(fontSize: 9, color: Colors.white, overflow: TextOverflow.ellipsis),
                          ),
                        )
                      ],
                    ),
                    Transform.rotate(
                        angle: rotation * (3.14159265359 / 180), // Rotate 45 degrees (in radians)
                        child: arrow
                            ? Image.asset(iconArrow)
                            : CachedNetworkImage(
                                imageUrl: iconPath,
                                width: 40,
                                height: 40,
                              )),
                    // )
                  ],
                )),
          ),
        ));
      } else {
        latlngList.add(LatLng(0, 0));
      }
    });
    first = false;
    Timer.periodic(Duration(seconds: 1), (timer) {
      if (_mapController != null) {
        setState(() {});
        _mapController.move(_mapController.center, _mapController.zoom + 0.01);
        timer.cancel();
      }
    });
  }
  //

  void _animatedMapMove(LatLng destLocation, double destZoom) {
    // Create some tweens. These serve to split up the transition from one location to another.
    // In our case, we want to split the transition be<tween> our current map center and the destination.
    final _latTween = Tween<double>(begin: _mapController.center.latitude, end: destLocation.latitude);
    final _lngTween = Tween<double>(begin: _mapController.center.longitude, end: destLocation.longitude);
    final _zoomTween = Tween<double>(begin: _mapController.zoom, end: destZoom);

    // Create a animation controller that has a duration and a TickerProvider.
    var controller = AnimationController(duration: const Duration(milliseconds: 500), vsync: this);
    // The animation determines what path the animation will take. You can try different Curves values, although I found
    // fastOutSlowIn to be my favorite.
    Animation<double> animation = CurvedAnimation(parent: controller, curve: Curves.fastOutSlowIn);

    controller.addListener(() {
      _mapController.move(LatLng(_latTween.evaluate(animation), _lngTween.evaluate(animation)), _zoomTween.evaluate(animation));
    });

    animation.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        controller.dispose();
      } else if (status == AnimationStatus.dismissed) {
        controller.dispose();
      }
    });

    controller.forward();
  }

  void updateMarker(List<DeviceItem> dev) async {
    moving = 0;
    idle = 0;
    stop = 0;
    offline = 0;
    dev.forEach((element) {
      String movingColor = element.iconColors!.moving!;
      String stopped = element.iconColors!.stopped!;
      String offlineColor = element.iconColors!.offline!;
      String engine = element.iconColors!.engine!;

      String iconArrow = "assets/images/arrow-red.png";

      if (movingColor == element.iconColor) {
        moving++;
        iconArrow = "assets/images/arrow-green.png";
      } else if (engine == element.iconColor) {
        idle++;
        iconArrow = "assets/images/arrow-yellow.png";
      } else if (stopped == element.iconColor) {
        stop++;
        iconArrow = "assets/images/arrow-yellow.png";
      } else if (offlineColor == element.iconColor) {
        stop++;
        iconArrow = "assets/images/arrow-red.png";
      } else {
        stop++;
        iconArrow = "assets/images/arrow-red.png";
      }

      if (element.deviceData!.active.toString() == "0") {
        _markers.removeWhere((m) => m.key == Key(element.id.toString()));
      } else {
        var iconPath = "$SERVER_URL/" + element.icon!.path!;

        _markers.removeWhere((m) => m.key == Key(element.id.toString()));

        //

        double rotation = 0;
        bool arrow = false;

        if (element.iconType == "icon") {
          rotation = 0;
        } else if (element.iconType == "rotating") {
          rotation = double.parse(element.course.toString());
        } else if (element.iconType == "arrow") {
          arrow = true;
          rotation = double.parse(element.course.toString());
        } else {
          rotation = double.parse(element.course.toString());
        }

        if (_selectedDeviceId == element.id) {
          polylineCoordinates.add(LatLng(double.parse(element.lat.toString()), double.parse(element.lng.toString())));
          moveToMarker();
          device = element;
        }

        if (filter == "moving") {
          if (movingColor == element.iconColor) {
            _markers.add(
              Marker(
                width: 100.0,
                height: 65.0,
                key: Key(element.id.toString()),
                point: LatLng(double.parse(element.lat.toString()), double.parse(element.lng.toString())),
                child: GestureDetector(
                    onTap: () {
                      device = element;
                      //mapController.moveCamera(cameraUpdate);
                      _selectedDeviceId = element.id!;

                      pinPillPosition = 30;
                      streetView = true;
                      slidingPanelHeight = 130;
                      streetView = true;
                      polylineCoordinates.clear();
                      element.tail!.forEach((tail) {
                        polylineCoordinates.add(LatLng(double.parse(tail.lat.toString()), double.parse(tail.lng.toString())));

                        polylines.add(Polyline(points: polylineCoordinates, color: Colors.blue, strokeWidth: 4));
                      });
                      moveToMarker();
                      setState(() {});
                    },
                    child: Container(
                        width: 90,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 90,
                                  padding: EdgeInsets.all(5),
                                  decoration: BoxDecoration(color: CustomColor.primaryColor, borderRadius: BorderRadius.circular(5)),
                                  child: Text(
                                    element.name!,
                                    style: TextStyle(fontSize: 9, color: Colors.white, overflow: TextOverflow.ellipsis),
                                  ),
                                )
                              ],
                            ),
                            Transform.rotate(
                              angle: rotation * (3.14159265359 / 180), // Rotate 45 degrees (in radians)
                              child: GestureDetector(
                                  child: arrow
                                      ? Image.asset(iconArrow)
                                      : CachedNetworkImage(
                                          imageUrl: iconPath,
                                          width: 40,
                                          height: 40,
                                        )),
                              // )
                            ),
                          ],
                        ))),
              ),
            );
          }
        }

        if (filter == "idle") {
          if (engine == element.iconColor) {
            _markers.add(
              Marker(
                width: 100.0,
                height: 65.0,
                key: Key(element.id.toString()),
                point: LatLng(double.parse(element.lat.toString()), double.parse(element.lng.toString())),
                child: GestureDetector(
                    onTap: () {
                      device = element;
                      //mapController.moveCamera(cameraUpdate);
                      _selectedDeviceId = element.id!;

                      pinPillPosition = 30;
                      streetView = true;
                      slidingPanelHeight = 130;
                      streetView = true;
                      polylineCoordinates.clear();
                      element.tail!.forEach((tail) {
                        polylineCoordinates.add(LatLng(double.parse(tail.lat.toString()), double.parse(tail.lng.toString())));

                        polylines.add(Polyline(points: polylineCoordinates, color: Colors.blue, strokeWidth: 4));
                      });
                      moveToMarker();
                      setState(() {});
                    },
                    child: Container(
                        width: 90,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 90,
                                  padding: EdgeInsets.all(5),
                                  decoration: BoxDecoration(color: CustomColor.primaryColor, borderRadius: BorderRadius.circular(5)),
                                  child: Text(
                                    element.name!,
                                    style: TextStyle(fontSize: 9, color: Colors.white, overflow: TextOverflow.ellipsis),
                                  ),
                                )
                              ],
                            ),
                            Transform.rotate(
                              angle: rotation * (3.14159265359 / 180), // Rotate 45 degrees (in radians)
                              child: GestureDetector(
                                  child: arrow
                                      ? Image.asset(iconArrow)
                                      : CachedNetworkImage(
                                          imageUrl: iconPath,
                                          width: 50,
                                          height: 50,
                                        )),
                              // )
                            ),
                          ],
                        ))),
              ),
            );
          }
        }

        if (filter == "offline") {
          // if(stopped == element.iconColor){
          //   _markers.add(
          //     Marker(
          //       width: 100.0,
          //       height: 65.0,
          //       key: Key(element.id.toString()),
          //       point: LatLng(double.parse(element.lat.toString()),
          //           double.parse(element.lng.toString())),
          //       builder: (ctx) =>
          //           GestureDetector(
          //               onTap: () {
          //                 device = element;
          //                 //mapController.moveCamera(cameraUpdate);
          //                 _selectedDeviceId = element.id!;
          //
          //                 pinPillPosition = 30;
          //                 streetView = true;
          //                 slidingPanelHeight = 130;
          //                 streetView = true;
          //                 polylineCoordinates.clear();
          //                 element.tail!.forEach((tail) {
          //                   polylineCoordinates.add(LatLng(double.parse(tail.lat.toString()), double.parse(tail.lng.toString())));
          //
          //                   polylines.add(
          //                       Polyline(
          //                           points: polylineCoordinates,
          //                           color: Colors.blue,
          //                           strokeWidth: 4
          //                       ));
          //                 });
          //                 moveToMarker();
          //                 setState(() {
          //
          //                 });
          //               },
          //               child: Container(
          //                   width: 90,
          //                   child: Column(
          //                     children: [
          //                       Row(
          //                         children: [
          //                           Container(
          //                             width: 90,
          //                             padding: EdgeInsets.all(5),
          //                             decoration: BoxDecoration(
          //                                 color: CustomColor.primaryColor,
          //                                 borderRadius: BorderRadius.circular(5)),
          //                             child: Text(element.name!, style: TextStyle(fontSize: 9, color: Colors.white, overflow: TextOverflow.ellipsis),),
          //                           )
          //                         ],
          //                       ),
          //                       Transform.rotate(
          //                         angle: rotation * (3.14159265359 / 180), // Rotate 45 degrees (in radians)
          //                         child: GestureDetector(
          //                             child: arrow ? Image.asset(iconArrow) : CachedNetworkImage(imageUrl:iconPath, width: 40, height: 40,)
          //                         ),
          //                         // )
          //                       ),
          //                     ],
          //                   ))),
          //     ),
          //   );
          // }

          if (offlineColor == element.iconColor) {
            _markers.add(
              Marker(
                width: 100.0,
                height: 65.0,
                key: Key(element.id.toString()),
                point: LatLng(double.parse(element.lat.toString()), double.parse(element.lng.toString())),
                child: GestureDetector(
                    onTap: () {
                      device = element;
                      //mapController.moveCamera(cameraUpdate);
                      _selectedDeviceId = element.id!;

                      pinPillPosition = 30;
                      streetView = true;
                      slidingPanelHeight = 130;
                      streetView = true;
                      polylineCoordinates.clear();
                      element.tail!.forEach((tail) {
                        polylineCoordinates.add(LatLng(double.parse(tail.lat.toString()), double.parse(tail.lng.toString())));

                        polylines.add(Polyline(points: polylineCoordinates, color: Colors.blue, strokeWidth: 4));
                      });
                      moveToMarker();
                      setState(() {});
                    },
                    child: Container(
                        width: 90,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 90,
                                  padding: EdgeInsets.all(5),
                                  decoration: BoxDecoration(color: CustomColor.primaryColor, borderRadius: BorderRadius.circular(5)),
                                  child: Text(
                                    element.name!,
                                    style: TextStyle(fontSize: 9, color: Colors.white, overflow: TextOverflow.ellipsis),
                                  ),
                                )
                              ],
                            ),
                            Transform.rotate(
                              angle: rotation * (3.14159265359 / 180), // Rotate 45 degrees (in radians)
                              child: GestureDetector(
                                  child: arrow
                                      ? Image.asset(iconArrow)
                                      : CachedNetworkImage(
                                          imageUrl: iconPath,
                                          width: 40,
                                          height: 40,
                                        )),
                              // )
                            ),
                          ],
                        ))),
              ),
            );
          }
        }

        if (filter == "all") {
          _markers.add(
            Marker(
              width: 100.0,
              height: 65.0,
              key: Key(element.id.toString()),
              point: LatLng(double.parse(element.lat.toString()), double.parse(element.lng.toString())),
              child: GestureDetector(
                  onTap: () {
                    device = element;
                    //mapController.moveCamera(cameraUpdate);
                    _selectedDeviceId = element.id!;

                    pinPillPosition = 30;
                    streetView = true;
                    slidingPanelHeight = 130;
                    streetView = true;
                    polylineCoordinates.clear();
                    element.tail!.forEach((tail) {
                      polylineCoordinates.add(LatLng(double.parse(tail.lat.toString()), double.parse(tail.lng.toString())));

                      polylines.add(Polyline(points: polylineCoordinates, color: Colors.blue, strokeWidth: 4));
                    });
                    setState(() {});
                    moveToMarker();
                  },
                  child: Container(
                      width: 90,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 90,
                                padding: EdgeInsets.all(5),
                                decoration: BoxDecoration(color: CustomColor.primaryColor, borderRadius: BorderRadius.circular(5)),
                                child: Text(
                                  element.name!,
                                  style: TextStyle(fontSize: 9, color: Colors.white, overflow: TextOverflow.ellipsis),
                                ),
                              )
                            ],
                          ),
                          Transform.rotate(
                            angle: rotation * (3.14159265359 / 180), // Rotate 45 degrees (in radians)
                            child: GestureDetector(
                                child: arrow
                                    ? Image.asset(iconArrow)
                                    : CachedNetworkImage(
                                        imageUrl: iconPath,
                                        width: 40,
                                        height: 40,
                                      )),
                            // )
                          ),
                        ],
                      ))),
            ),
          );
        }
      }
    });
    superclusterImmutableController.replaceAll(_markers);
  }

  Future<ui.Image> getImageFromPath(String imagePath) async {
    //String fullPathOfImage = await getFileData(imagePath);

    //File imageFile = File(fullPathOfImage);
    ByteData bytes = await rootBundle.load(imagePath);
    Uint8List imageBytes = bytes.buffer.asUint8List();
    //Uint8List imageBytes = imageFile.readAsBytesSync();

    final Completer<ui.Image> completer = new Completer();

    ui.decodeImageFromList(imageBytes, (ui.Image img) {
      return completer.complete(img);
    });
    return completer.future;
  }

  void _trafficEnabledPressed() {
    setState(() {
      _trafficEnabled = _trafficEnabled == false ? true : false;
      if (_trafficEnabled) {
        mayLayer = "https://mt0.google.com/vt/lyrs=m,traffic&hl=en&x={x}&y={y}&z={z}&s=Ga";
      } else {
        mayLayer = "https://mt0.google.com/vt/lyrs=m&hl=en&x={x}&y={y}&z={z}&s=Ga";
      }
    });
  }

  double calculateDistance(lat1, lon1, lat2, lon2) {
    var p = 0.017453292519943295;
    var c = cos;
    var a = 0.5 - c((lat2 - lat1) * p) / 2 + c(lat1 * p) * c(lat2 * p) * (1 - c((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a));
  }

  void _reloadMap() {
    device = null;
    _selectedDeviceId = 0;
    setState(() {});
    slidingPanelHeight = 0;
    _pc.close();
    pinPillPosition = -200;
    setState(() {
      streetView = false;
      _mapController.move(latlngList.first, 2);
      _mapController.fitBounds(
        LatLngBounds.fromPoints(latlngList),
        options: FitBoundsOptions(padding: EdgeInsets.all(50)),
      );
    });
    Fluttertoast.showToast(
        msg: ("showingAllDevices").tr,
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.CENTER,
        timeInSecForIosWeb: 1,
        backgroundColor: Colors.black54,
        textColor: Colors.white,
        fontSize: 16.0);
  }

  void _streetView() {
    // launch("http://maps.google.com/maps?q=&layer=c&cbll=" +
    //     widget.model.positions![_selectedDeviceId]!.latitude.toString() +
    //     "," +
    //     widget.model.positions![_selectedDeviceId]!.longitude.toString());
  }

  void moveToMarker() {
    //mapController.moveCamera(cameraUpdate);
    polylineCoordinates.clear();
    device!.tail!.forEach((tail) {
      polylineCoordinates.add(LatLng(double.parse(tail.lat.toString()), double.parse(tail.lng.toString())));
    });
    polylines.add(Polyline(points: polylineCoordinates, color: Colors.blue, strokeWidth: 4));
    if (device!.lat != null) {
      _animatedMapMove(LatLng(double.parse(device!.lat!.toString()), double.parse(device!.lng.toString())), 16);

      // Navigator.pop(context);
    }
  }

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

  void _select(Choice choice) {
    setState(() {
      _selectedChoice = choice;
    });

    if (_selectedChoice.title == ('googleMap').tr) {
      prefs.setString("map", "google");
      Phoenix.rebirth(context);
    } else if (_selectedChoice.title == ('openStreet').tr) {
      prefs.setString("map", "openStreet");
      Phoenix.rebirth(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    menuChoices = <Choice>[
      Choice(title: ('openStreetMap').tr, icon: Icons.map),
      Choice(title: ('googleMapNormal').tr, icon: Icons.map),
      Choice(title: ('googleMapHybrid').tr, icon: Icons.map),
      Choice(title: ('googleMapSatellite').tr, icon: Icons.map),
    ];

    return new Scaffold(
        key: _drawerKey,
        drawer: SizedBox(
          width: 250,
          child: navigationDrawer(), // Elimina el Obx envolviendo esta llamada
        ),
        appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.white,
            automaticallyImplyLeading: false,
            title: Text(
              device != null ? device!.name! : ("map").tr, 
              style: TextStyle(
                color: CustomColor.primaryColor,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              )
            ),
            iconTheme: IconThemeData(
              color: CustomColor.primaryColor,
            ),
            leading: _selectedDeviceId > 0
                ? IconButton(
              icon: m.Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => {_reloadMap()},
            )
                : null,
            actions: <Widget>[
             

            ]),
        body: Padding(
          padding: EdgeInsets.only(bottom: 60), // Espacio para la barra de navegación inferior
          child: GetX<DataController>(
              init: DataController(),
              builder: (controller) {
                if (controller.devices.isNotEmpty) {
                  if (first) {
                    addMarker(controller);
                    first = false;
                  } else {
                    updateMarker(controller.onlyDevices);
                  }
                }
                devicesListGroup = controller.devices;
                devicesList = controller.onlyDevices;
                return !controller.isLoading.value ? slidingPanel() : const Center(child: CircularProgressIndicator());
              }),
        ));
  }

  Widget slidingPanel() {
    return SlidingUpPanel(
        minHeight: slidingPanelHeight,
        parallaxEnabled: true,
        controller: _pc,
        maxHeight: MediaQuery.of(context).size.height * 0.65,
        parallaxOffset: .7,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(18.0), topRight: Radius.circular(18.0)),
        panel: _selectedDeviceId != 0 ? bottomPanelView() : new Container(),
        body: latlngList.isNotEmpty ? buildMap() : Center(child: CircularProgressIndicator()));
  }

  void selectedMapType(Choice choice) {
    setState(() {
      if (choice.title == ("openStreetMap").tr) {
        prefs.setString(PREF_MAP_TYPE, "1");
        mayLayer = "https://tile.openstreetmap.org/{z}/{x}/{y}.png";
      } else if (choice.title == ("googleMapNormal").tr) {
        prefs.setString(PREF_MAP_TYPE, "2");
        // mayLayer = "https://mt0.google.com/vt/lyrs=m,traffic&hl=en&x={x}&y={y}&z={z}&s=Ga";
        mayLayer = "https://mt0.google.com/vt/lyrs=m&hl=en&x={x}&y={y}&z={z}&s=Ga";
      } else if (choice.title == ("googleMapHybrid").tr) {
        prefs.setString(PREF_MAP_TYPE, "3");
        mayLayer = "http://mt0.google.com/vt/lyrs=y&hl=en&x={x}&y={y}&z={z}";
      } else if (choice.title == ("googleMapSatellite").tr) {
        prefs.setString(PREF_MAP_TYPE, "4");
        mayLayer = "http://mt0.google.com/vt/lyrs=s&hl=en&x={x}&y={y}&z={z}";
      }
    });
  }

  void _removeMarkerName() {
    if (isTextEnabled) {
      setState(() {
        isTextEnabled = false;
      });
    } else {
      setState(() {
        isTextEnabled = true;
      });
    }
  }

  Widget buildMap() {
    return Stack(
      children: <Widget>[
        Container(
            //padding: const EdgeInsets.fromLTRB(5, 20, 5, 0),
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                zoom: 1,
                boundsOptions: FitBoundsOptions(padding: EdgeInsets.all(50)),
                bounds: LatLngBounds.fromPoints(latlngList),
                minZoom: 2,
                maxZoom: 18,
                interactiveFlags: InteractiveFlag.all & ~InteractiveFlag.rotate, // Deshabilita la rotación del mapa
              ),
              children: [
                TileLayer(urlTemplate: mayLayer),
                PolylineLayer(
                  polylines: polylines,
                ),
                CustomCircleLayer(
                  circles: _circles,
                ),
                CurrentLocationLayer(
                  followCurrentLocationStream: _followCurrentLocationStreamController.stream,
                  // followOnLocationUpdate: _followOnLocationUpdate,
                ),
                PolygonLayer(polygons: polygons),
                // Show clustered markers when clusteringEnabled, otherwise show plain MarkerLayer
                clusteringEnabled
                    ? SuperclusterLayer.immutable(
                        initialMarkers: _markers, // Provide your own
                        controller: superclusterImmutableController,
                        clusterWidgetSize: const Size(40, 40),
                        builder: (BuildContext context, LatLng position, int markerCount, ClusterDataBase? extraClusterData) {
                          return Stack(
                            children: [
                              Container(
                                decoration: new BoxDecoration(
                                  color: CustomColor.primaryColor,
                                  shape: BoxShape.circle,
                                  border: new Border.all(
                                    color: Colors.white,
                                    width: 2.5,
                                  ),
                                ),
                                child: new Center(
                                  child: new Text(
                                    markerCount.toString(),
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                              )
                            ],
                          );
                        },
                        calculateAggregatedClusterData: true,
                        loadingOverlayBuilder: (BuildContext context) {
                          return Container();
                        },
                        indexBuilder: IndexBuilders.rootIsolate,
                      )
                    : MarkerLayer(markers: _markers),
              ],
            )),

        isLoading ? Center(child: CircularProgressIndicator()) : Container(),
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 20, 10, 0),
          child: Align(
            alignment: Alignment.topRight,
            child: Column(
              children: <Widget>[
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: CustomColor.primaryColor.withOpacity(0.2),
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {},
                      child: Container(
                        width: 48,
                        height: 48,
                        child: PopupMenuButton<Choice>(
                          onSelected: selectedMapType,
                          icon: m.Icon(Icons.map_rounded, size: 24.0, color: CustomColor.primaryColor),
                          itemBuilder: (BuildContext context) {
                            return menuChoices.map((Choice choice) {
                              return PopupMenuItem<Choice>(
                                value: choice,
                                child: Text(choice.title),
                              );
                            }).toList();
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: (_trafficEnabled ? Colors.orange : Colors.grey).withOpacity(0.2),
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _trafficEnabledPressed,
                      child: Container(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.traffic_rounded,
                          color: _trafficEnabled ? Colors.orange : Colors.grey,
                          size: 24.0,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withOpacity(0.2),
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _reloadMap,
                      child: Container(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.refresh_rounded,
                          color: Colors.blue,
                          size: 24.0,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: (clusteringEnabled ? CustomColor.primaryColor : Colors.grey).withOpacity(0.2),
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final p = await SharedPreferences.getInstance();

                        // Toggle the in-memory flag first so UI updates immediately
                        clusteringEnabled = !clusteringEnabled;

                        // Persist the new state (17.0 = enabled, 0.0 = disabled)
                        await p.setDouble(CLUSTERING, clusteringEnabled ? 17.0 : 0.0);

                        // Rebuild clusters or markers depending on new state
                        try {
                          if (clusteringEnabled) {
                            superclusterImmutableController.replaceAll(_markers);
                          } else {
                            // when disabling clustering we can still call replaceAll
                            // to ensure internal indexes are consistent
                            superclusterImmutableController.replaceAll(_markers);
                          }
                        } catch (e) {
                          // ignore: avoid_print
                          print('Error refreshing clusters: $e');
                        }

                        setState(() {});
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        child: Icon(
                          FontelloIcons.grouping,
                          color: clusteringEnabled ? CustomColor.primaryColor : Colors.grey,
                          size: 24.0,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: (geofenceEnabled ? CustomColor.primaryColor : Colors.grey).withOpacity(0.2),
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        setState(() {
                          isLoading = true;
                          if (geofenceEnabled) {
                            setState(() {
                              geofenceEnabled = false;
                              _circles.clear();
                              polygons.clear();
                              prefs.setBool(PREF_GEOFENCES_ENABLED, false);
                              isLoading = false;
                            });
                          } else {
                            setState(() {
                              geofenceEnabled = true;
                              if (geofenceEnabled) {
                                getFences();
                              }
                              prefs.setBool(PREF_GEOFENCES_ENABLED, true);
                            });
                          }
                        });
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        child: Icon(
                          FontelloIcons.geofence,
                          color: geofenceEnabled ? CustomColor.primaryColor : Colors.grey,
                          size: 24.0,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: CustomColor.primaryColor.withOpacity(0.2),
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        double zoom = _mapController.zoom;
                        _mapController.move(_mapController.center, zoom + 1);
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.add_rounded,
                          color: CustomColor.primaryColor,
                          size: 26.0,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: CustomColor.primaryColor.withOpacity(0.2),
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        double zoom = _mapController.zoom;
                        _mapController.move(_mapController.center, zoom - 1);
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.remove_rounded,
                          color: CustomColor.primaryColor,
                          size: 26.0,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Visibility(
                  visible: streetView,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: CustomColor.primaryColor.withOpacity(0.2),
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          showSavedCommandDialog();
                        },
                        child: Container(
                          width: 48,
                          height: 48,
                          child: Icon(
                            Icons.settings_remote_rounded,
                            color: CustomColor.primaryColor,
                            size: 24.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12),
                Visibility(
                    visible: streetView,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: CustomColor.primaryColor.withOpacity(0.2),
                            blurRadius: 8,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () async {
                            String origin = device!.lat!.toString() + "," + device!.lng!.toString(); // lat,long like 123.34,68.56

                            String query = Uri.encodeComponent(origin);
                            String shareText = 'Nombre: ${device!.name!} \nIMEI: ${device!.deviceData!.traccar!.uniqueId}\n\nhttps://www.google.com/maps/search/?api=1&query=$query';
                            await Share.share(
                                shareText,
                                subject: 'Informacion de dispositivo');
                          },
                          child: Container(
                            width: 48,
                            height: 48,
                            child: Icon(
                              Icons.share_rounded,
                              color: CustomColor.primaryColor,
                              size: 24.0,
                            ),
                          ),
                        ),
                      ),
                    )),
                SizedBox(height: 12),
                Visibility(
                    visible: streetView,
                    child: FloatingActionButton(
                      heroTag: "streetView",
                      mini: true,
                      backgroundColor: CustomColor.secondaryColor,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      foregroundColor: CustomColor.primaryColor,
                      child: const FaIcon(FontAwesomeIcons.streetView, size: 30.0),
                      onPressed: () async {
                        String origin = device!.lat.toString() + "," + device!.lng.toString(); // lat,long like 123.34,68.56
                        launch("https://www.google.com/maps/@?api=1&map_action=pano&viewpoint=" +
                            device!.lat.toString() +
                            "," +
                            device!.lng.toString() +
                            "&heading=0&pitch=0&fov=80");
                      },
                    )),
                FloatingActionButton(
                  foregroundColor: CustomColor.primaryColor,
                  mini: true,
                  backgroundColor: CustomColor.secondaryColor,
                  onPressed: () {
                    _followCurrentLocationStreamController.add(18);
                  },
                  child: const m.Icon(
                    Icons.my_location,
                  ),
                ),
                // Visibility(
                //     visible: streetView,
                //     child: FloatingActionButton(
                //       heroTag: "lock",
                //       mini: true,
                //       onPressed: (){
                //       Map<String, String>  requestBody = <String, String>{
                //           'id': "",
                //           'device_id':  device['id'].toString(),
                //           'type': "engineResume"
                //         };
                //       APIService.sendCommands(requestBody).then((res) => {
                //
                //       });
                //       },
                //       materialTapTargetSize: MaterialTapTargetSize.padded,
                //       backgroundColor: Colors.white,
                //       foregroundColor: CustomColor.primaryColor,
                //       child: const Icon(Icons.key, size: 25.0),
                //     )),
              ],
            ),
          ),
        ),
        Stack(
          children: [
            Positioned(
              left: 10,
              top: 20,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: CustomColor.primaryColor.withOpacity(0.3),
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      _drawerKey.currentState!.openDrawer();
                      setState(() {});
                    },
                    child: Container(
                      width: 48,
                      height: 48,
                      child: Icon(
                        Icons.menu_rounded,
                        color: CustomColor.primaryColor,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        Visibility(
            visible: streetView,
            child: device != null
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(5, 200, 5, 0),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Column(
                        children: <Widget>[
                          Padding(
                              padding:
                                  MediaQuery.of(context).size.aspectRatio > 0.55 ? EdgeInsets.only(top: 60) : EdgeInsets.only(top: 260),
                              child: Container(
                                  width: 60,
                                  height: 60,
                                  alignment: Alignment.center,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text(
                                        device!.speed!.toString(),
                                        style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 15),
                                      ),
                                      Text(
                                        "Km/hr",
                                        style: TextStyle(color: Colors.black, fontSize: 11),
                                      )
                                    ],
                                  ),
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white,
                                      border: Border.all(
                                        color: CustomColor.primaryColor,
                                        width: 5,
                                      ))))
                        ],
                      ),
                    ),
                  )
                : Container()),
        Visibility(
            visible: streetView,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(5, 540, 5, 0),
              child: Align(
                alignment: Alignment.topLeft,
                child: Column(
                  children: <Widget>[
                    //             FloatingActionButton(
                    //             heroTag: "lock",
                    //              mini: true,
                    //            onPressed: () {
                    //            _showEngineOnOFF();
                    //        },
                    //      materialTapTargetSize: MaterialTapTargetSize.padded,
                    //      backgroundColor: CustomColor.primaryColor,
                    //    foregroundColor: CustomColor.secondaryColor,
                    //  child: const m.Icon(Icons.lock, size: 25.0),
                    //        ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  void loadingBuilder() {}

  Future<void> _showEngineOnOFF() async {
    Widget cancelButton = TextButton(
      child: Text(('cancel').tr),
      onPressed: () {
        Navigator.pop(context);
      },
    );

    Widget onButton = TextButton(
      child: Text(('on').tr),
      onPressed: () {
        Map<String, String> requestBody;
        requestBody = <String, String>{'id': "", 'device_id': device!.id.toString(), 'type': "engineResume"};

        APIService.sendCommands(requestBody).then((res) => {});
      },
    );
    Widget offButton = TextButton(
      child: Text(('off').tr),
      onPressed: () {
        Map<String, String> requestBody;
        requestBody = <String, String>{'id': "", 'device_id': device!.id.toString(), 'type': "engineStop"};

        APIService.sendCommands(requestBody).then((res) => {});
      },
    );
    // set up the AlertDialog
    AlertDialog alert = AlertDialog(
      title: Text(('fuelCutOff').tr),
      content: Text(('areYouSure').tr),
      actions: [
        cancelButton,
        onButton,
        offButton,
      ],
    );

    // show the dialog
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return alert;
      },
    );
  }

  Widget bottomPanelView() {
    Color? color;

    String status = "";

    if (device!.iconColor != null) {
      if (device!.iconColor == "green") {
        color = Colors.green;
        status = ("driving").tr;
      } else if (device!.iconColor == "yellow") {
        color = YELLOW_CUSTOM;
        status = ("idle").tr;
      } else if (device!.iconColor == "red") {
        color = YELLOW_CUSTOM;
        status = ("stopped").tr;
      } else {
        color = Colors.black;
        status = ("offline").tr;
      }
    }

    double width = MediaQuery.of(context).size.width;
    double fontWidth = MediaQuery.of(context).size.aspectRatio;
    double iconWidth = 20;
    List<Widget> sensors = [];

    try {
      device!.sensors!.forEach((sensor) {
        if (sensor['value'] != null) {
          sensors.add(Container(
              width: width / 1.2,
              padding: EdgeInsets.all(5),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.center, children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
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
                        Padding(padding: EdgeInsets.only(left: 5)),
                        Text(sensor["name"], style: TextStyle(fontSize: fontWidth * 23)),
                      ],
                    ),
                    Text(
                      sensor['value'] == 'ON' ? 'Encendido' : sensor['value'] == 'OFF' ? 'Apagado' : sensor['value'],
                      style: TextStyle(fontSize: fontWidth * 20),
                    )
                  ],
                )
              ])));
        }
      });
    } catch (e) {}

    return Container(
      width: MediaQuery.of(context).size.width / 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(padding: EdgeInsets.all(3)),
          // Handle drag indicator
          Center(
            child: Container(
              width: 50,
              height: 5,
              margin: EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          
          // Header con información del dispositivo
          Container(
            margin: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            padding: EdgeInsets.all(15),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color!.withOpacity(0.8), color.withOpacity(0.6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.3),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                )
              ],
            ),
            child: Row(
              children: [
                // Icono del vehículo con animación
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      )
                    ],
                  ),
                  child: Icon(Icons.directions_car, color: color, size: 30),
                ),
                SizedBox(width: 15),
                // Nombre y estado
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        device!.name!,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 4),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Botones de acción con nuevo diseño
          Container(
            margin: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildActionButton(
                  icon: Icons.info_outline,
                  label: 'Info',
                  color: Colors.blue,
                  onTap: () {
                    Navigator.pushNamed(context, "/deviceInfo", 
                        arguments: DeviceArguments(device!.id!, device!.name!, device));
                  },
                ),
                _buildActionButton(
                  icon: Icons.directions,
                  label: 'Ruta',
                  color: Colors.green,
                  onTap: () async {
                    String origin = device!.lat!.toString() + "," + device!.lng!.toString();
                    var url = '';
                    var urlAppleMaps = '';
                    if (Platform.isAndroid) {
                      String query = Uri.encodeComponent(origin);
                      url = "https://www.google.com/maps/search/?api=1&query=$query";
                      await launch(url);
                    } else {
                      urlAppleMaps = 'https://maps.apple.com/?q=$origin';
                      url = "comgooglemaps://?saddr=&daddr=$origin&directionsmode=driving";
                      if (await canLaunch(url)) {
                        await launch(url);
                      } else {
                        if (await canLaunch(url)) {
                          await launch(url);
                        } else if (await canLaunch(urlAppleMaps)) {
                          await launch(urlAppleMaps);
                        } else {
                          throw 'Could not launch $url';
                        }
                        throw 'Could not launch $url';
                      }
                    }
                  },
                ),
                _buildActionButton(
                  icon: Icons.share,
                  label: 'Compartir',
                  color: Colors.orange,
                  onTap: () {
                    showShareDialog(context, device);
                  },
                ),
                _buildActionButton(
                  icon: Icons.play_circle_outline,
                  label: 'Playback',
                  color: Colors.purple,
                  onTap: () {
                    showReportDialog(context, ('playback'));
                  },
                ),
              ],
            ),
          ),
          
          Divider(thickness: 1, color: Colors.grey[300]),
          
          // Información del vehículo en tarjetas
          Container(
            margin: EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                // Primera fila de información
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoCard(
                        icon: Icons.speed,
                        title: 'Velocidad',
                        value: device!.speed!.toString() + " " + device!.distanceUnitHour!,
                        color: Colors.blue,
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: _buildInfoCard(
                        icon: Icons.access_time,
                        title: 'Última actualización',
                        value: device!.time!,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                // Segunda fila de información
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoCard(
                        icon: Icons.timer_rounded,
                        title: 'Tiempo detenido',
                        value: device!.stopDuration!,
                        color: Colors.orange,
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: _buildInfoCard(
                        icon: Icons.navigation,
                        title: 'Curso',
                        value: device!.course.toString() + "°",
                        color: Colors.purple,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                // Tercera fila - Altitud
                _buildInfoCard(
                  icon: Icons.stacked_bar_chart,
                  title: ('altitude').tr,
                  value: device!.altitude.toString() + " m",
                  color: Colors.teal,
                ),
                SizedBox(height: 8),
                // Ubicación con diseño especial
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      )
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: m.Icon(Icons.location_on, color: Colors.red, size: 20),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ubicación',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[600],
                              ),
                            ),
                            SizedBox(height: 4),
                            addressLoad(
                              double.parse(device!.lat.toString()).toString(),
                              double.parse(device!.lng.toString()).toString(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          SizedBox(height: 10),
          
          // Botón de comandos rediseñado
          Container(
            margin: EdgeInsets.symmetric(horizontal: 10),
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                showSavedCommandDialog();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: CustomColor.primaryColor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.settings_remote_rounded, size: 20),
                  SizedBox(width: 8),
                  Text(
                    ('commandTitle').tr,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Contenido con scroll - Expanded con SingleChildScrollView
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                padding: EdgeInsets.all(10),
                width: MediaQuery.of(context).size.width * 100,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    sensors.isNotEmpty
                        ? Container(
                            margin: EdgeInsets.only(top: 15, bottom: 8),
                            child: Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: m.Icon(Icons.sensors, color: Colors.blue, size: 20),
                                ),
                                SizedBox(width: 10),
                                Text(
                                  ('sensors').tr,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Container(),
                    sensors.isNotEmpty
                        ? Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                                padding: EdgeInsets.all(12),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: sensors,
                                )))
                        : Container(),
                    services(),
                    driver(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget services() {
    double width = MediaQuery.of(context).size.width;
    double fontWidth = MediaQuery.of(context).size.aspectRatio;
    List<Widget> services = [];
    if (device!.services != null) {
      device!.services!.forEach((element) {
        try {
          services.add(Container(
              width: width / 1.1,
              padding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: m.Icon(Icons.build, color: Colors.orange, size: 16),
                      ),
                      SizedBox(width: 10),
                      Text(
                        element["name"],
                        style: TextStyle(
                          fontSize: fontWidth * 26,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      element['value'],
                      style: TextStyle(
                        fontSize: fontWidth * 26,
                        fontWeight: FontWeight.w600,
                        color: Colors.orange[700],
                      ),
                    ),
                  ),
                ],
              )));
        } catch (e) {}
      });
    }
    return services.isNotEmpty
        ? Column(
            children: [
              Container(
                margin: EdgeInsets.only(top: 15, bottom: 8),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: m.Icon(Icons.miscellaneous_services, color: Colors.orange, size: 20),
                    ),
                    SizedBox(width: 10),
                    Text(
                      ('services').tr,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: services,
                    )),
              )
            ],
          )
        : Container();
  }

  Widget driver() {
    double width = MediaQuery.of(context).size.width;
    double fontWidth = MediaQuery.of(context).size.aspectRatio;
    List<Widget> services = [];
    if (device!.services != null) {
      try {
        services.add(Container(
            width: width / 1.1,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.center, children: <Widget>[
              Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDriverInfoRow(
                    icon: Icons.person,
                    label: ('name').tr,
                    value: device!.driverData!.name != null ? device!.driverData!.name : "-",
                    fontWidth: fontWidth,
                  ),
                  SizedBox(height: 8),
                  _buildDriverInfoRow(
                    icon: Icons.credit_card,
                    label: ('rfid').tr,
                    value: device!.driverData!.rfid != null ? device!.driverData!.rfid : "-",
                    fontWidth: fontWidth,
                  ),
                  SizedBox(height: 8),
                  _buildDriverInfoRow(
                    icon: Icons.email,
                    label: ('email').tr,
                    value: device!.driverData!.email! != null ? device!.driverData!.email! : "-",
                    fontWidth: fontWidth,
                  ),
                  SizedBox(height: 8),
                  _buildDriverInfoRow(
                    icon: Icons.phone,
                    label: ('phone').tr,
                    value: device!.driverData!.phone != null ? device!.driverData!.phone : "-",
                    fontWidth: fontWidth,
                  ),
                ],
              ),
            ])));
      } catch (e) {}
    }
    return Column(
      children: [
        Container(
          margin: EdgeInsets.only(top: 15, bottom: 8),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: m.Icon(Icons.person, color: Colors.purple, size: 20),
              ),
              SizedBox(width: 10),
              Text(
                ('Conductor').tr,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: services,
            ),
          ),
        )
      ],
    );
  }

  void showSavedCommandDialog() {
    _commands.clear();
    _commandsValue.clear();
    Dialog simpleDialog = Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: StatefulBuilder(builder: (BuildContext context, StateSetter setState) {
          Iterable list;
          APIService.getSavedCommands(device!.id.toString()).then((value) => {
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
                                                if (value == ('commandCustom').tr) {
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
                          if (_commandSelected == ('commandCustom').tr) ...[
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
                        child: Icon(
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
                          _buildShareRadioOption(context, setState, 0, "10 min", Icons.timer_outlined, 10),
                          SizedBox(height: 6),
                          _buildShareRadioOption(context, setState, 1, "15 min", Icons.timer_outlined, 15),
                          SizedBox(height: 6),
                          _buildShareRadioOption(context, setState, 2, "30 min", Icons.timer_outlined, 30),
                          SizedBox(height: 6),
                          _buildShareRadioOption(context, setState, 3, "60 min", Icons.timer_rounded, 60),
                          SizedBox(height: 6),
                          _buildShareRadioOption(context, setState, 4, "120 min", Icons.timer_rounded, 120),
                          SizedBox(height: 6),
                          _buildShareRadioOption(context, setState, 5, "180 min", Icons.timer_rounded, 180),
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

  Widget _buildShareRadioOption(BuildContext context, StateSetter setState, int value, String label, IconData icon, int time) {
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
              child: Icon(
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

  void sendCommand() {
    Map<String, String> requestBody;
    if (_commandSelected == "Custom Command") {
      requestBody = <String, String>{
        'id': "",
        'device_id': device!.id.toString(),
        'type': _commandsValue[_selectedCommand],
        'data': _customCommand.text
      };
    } else {
      requestBody = <String, String>{'id': "", 'device_id': device!.id.toString(), 'type': _commandsValue[_selectedCommand]};
    }

//comandocambioprueba
    if(_commandsValue[_selectedCommand] == 'custom' && _customCommand.text.isEmpty){
      Fluttertoast.showToast(
                  msg: ('Comando enviado'),
                  toastLength: Toast.LENGTH_SHORT,
                  gravity: ToastGravity.CENTER,
                  timeInSecForIosWeb: 1,
                  backgroundColor: Colors.green,
                  textColor: Colors.white,
                  fontSize: 16.0);
      Navigator.of(context).pop();
      return;
    }

    APIService.sendCommands(requestBody).then((res) => {
          if (res.statusCode == 200)
            {
              Fluttertoast.showToast(
                  msg: ('Comando enviado'),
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
                  msg: ('errorMsg'),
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

    APIService.sendCommands(requestBody).then((res) => {
          if (res.statusCode == 200)
            {
              Fluttertoast.showToast(
                  msg: ('Comando enviado'),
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
                  msg: ('errorMsg'),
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

  void shareLink(dynamic device) {
    DateTime currentDateTime = DateTime.now();
    Duration durationToAdd = Duration(minutes: expiryTime);
    DateTime newDateTime = currentDateTime.add(durationToAdd);
    APIService.generateShare(device.id.toString(), DateFormat('yyyy-MM-dd HH:mm:ss').format(newDateTime).toString(), device.name)
        .then((value) => {Share.share("Compartimos con usted el acceso en tiempo real a la ubicacion de la unidad : ${value.name}. Para acceder a la posicion, ingrese a \n $SERVER_URL/sharing/${value.hash}",
        subject: "Acceso compartido de : ${value.name}")});
  }

  Widget navigationDrawer() {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: DefaultTabController(
        length: 2,
        initialIndex: tabIndex,
        child: Scaffold(
          appBar: PreferredSize(
            preferredSize: Size.fromHeight(60),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: CustomColor.primaryColor.withOpacity(0.1),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: TabBar(
                labelColor: CustomColor.primaryColor,
                unselectedLabelColor: Colors.grey[400],
                labelStyle: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                unselectedLabelStyle: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.normal,
                ),
                indicator: UnderlineTabIndicator(
                  borderSide: BorderSide(
                    width: 3.0,
                    color: CustomColor.primaryColor,
                  ),
                  insets: EdgeInsets.symmetric(horizontal: 40.0),
                ),
                onTap: (index) {
                  tabIndex = index;
                },
                tabs: [
                  Tab(
                    icon: Icon(Icons.directions_car, size: 22),
                    text: ('Vehículos').tr,
                  ),
                  Tab(
                    icon: Icon(Icons.folder, size: 22),
                    text: ('Grupos').tr,
                  ),
                ],
              ),
            ),
          ),
          body: TabBarView(
            children: [
              navDrawer1(),
              navDrawer2(),
            ],
          ),
        ),
      ),
    );
  }

  Widget navDrawer2() {
    return Drawer(
      child: Column(
        children: <Widget>[
          Container(
            margin: EdgeInsets.fromLTRB(12, 16, 12, 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: CustomColor.primaryColor.withOpacity(0.15),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: ('search').tr,
                hintStyle: TextStyle(fontSize: 14, color: Colors.grey[400]),
                prefixIcon: Icon(Icons.search, color: CustomColor.primaryColor, size: 22),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, color: Colors.grey, size: 20),
                        onPressed: () {
                          _searchController.clear();
                          onSearchTextChanged('');
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              ),
              onChanged: onSearchTextChanged,
            ),
          ),
          if (_searchResult.isNotEmpty && _searchController.text.isNotEmpty)
            Expanded(
                child: ListView.builder(
              itemCount: _searchResult.length,
              itemBuilder: (context, index) {
                final device = _searchResult[index];
                return deviceCard(device, context);
              },
            ))
          else if (devicesListGroup.isNotEmpty)
            Expanded(
              child: ExpandedTileList.builder(
                itemCount: devicesListGroup.length,
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                maxOpened: 1,
                itemBuilder: (context, index, controller) {
                  final device = devicesListGroup[index];
                  return ExpandedTile(
                    theme: ExpandedTileThemeData(
                      headerColor: Colors.white,
                      headerRadius: 15.0,
                      headerPadding: EdgeInsets.all(16),
                      headerSplashColor: CustomColor.primaryColor.withOpacity(0.1),
                      contentPadding: EdgeInsets.all(0),
                      contentBackgroundColor: Colors.grey[50],
                    ),
                    controller: index == 2 ? controller.copyWith(isExpanded: true) : controller,
                    title: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: CustomColor.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.folder,
                              color: CustomColor.primaryColor,
                              size: 20,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              device.title.toString(),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: CustomColor.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${device.items?.length ?? 0}',
                              style: TextStyle(
                                color: CustomColor.primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      content: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(15),
                            bottomRight: Radius.circular(15),
                          ),
                        ),
                        height: (device.items ?? []).length > 6 ? 6 * 68 : (device.items ?? []).length * 68,
                        child: ListView.builder(
                          itemCount: device.items!.length,
                          scrollDirection: Axis.vertical,
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          itemBuilder: (context, index) {
                            final d = device.items![index];
                            return deviceCard(d, context);
                          },
                        ),
                      ),
                      onTap: () {
                        debugPrint("tapped!!");
                      },
                      onLongTap: () {
                        debugPrint("looooooooooong tapped!!");
                      },
                    );
                },
              ),
            )
        ],
      ).paddingOnly(bottom: 60),
    );
  }

  Widget navDrawer1() {
    return Drawer(
        child: new Column(children: <Widget>[
      Container(
        margin: EdgeInsets.fromLTRB(12, 16, 12, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: CustomColor.primaryColor.withOpacity(0.15),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: ('search').tr,
            hintStyle: TextStyle(fontSize: 14, color: Colors.grey[400]),
            prefixIcon: Icon(Icons.search, color: CustomColor.primaryColor, size: 22),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.clear, color: Colors.grey, size: 20),
                    onPressed: () {
                      _searchController.clear();
                      onSearchTextChanged('');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          ),
          onChanged: onSearchTextChanged,
        ),
      ),
      Expanded(
          child: _searchResult.length != 0 || _searchController.text.isNotEmpty
              ? ListView.builder(
                  itemCount: _searchResult.length,
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  itemBuilder: (context, index) {
                    final device = _searchResult[index];
                    return deviceCard(device, context);
                  },
                )
              : ListView.builder(
                  itemCount: devicesList.length,
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  itemBuilder: (context, index) {
                    final device = devicesList[index];
                    return deviceCard(device, context);
                  }))
    ]));
  }

  // Widget deviceGroupCard(Device device, BuildContext context, index){
  //   return ExpansionPanelList(
  //     expansionCallback: (int panelIndex, bool isExpanded) {
  //       setState(() {
  //         _expandedIndex = !isExpanded ? -1 : index;
  //       });
  //       //_onPanelTapped(index, isExpanded);
  //     },
  //     children: [
  //       ExpansionPanel(
  //         headerBuilder: (context, isExpanded) {
  //           return  Container(
  //               height: 20, child: Padding(padding: const EdgeInsets.only(left: 20, top: 10), child:Text(device.title.toString(), style: const TextStyle(fontWeight: FontWeight.bold),)));
  //         },
  //         body:Column(
  //             children: <Widget>[
  //               for(var item in device.items!)
  //                 deviceCard(item, context)
  //             ]),
  //         isExpanded:  _expandedIndex == index,
  //         canTapOnHeader: true,
  //       ),
  //     ],
  //   );
  // }

  Widget deviceCard(DeviceItem d, BuildContext context) {
    Color color;
    String? status;

    if (d.iconColor != null) {
      if (d.iconColor == "green") {
        color = Colors.green;
        status = ("driving").tr;
      } else if (d.iconColor == "yellow") {
        color = Colors.yellow;
        status = ("stopped").tr;
      } else {
        color = Colors.red;
        status = ("parked").tr;
      }
    } else {
      color = Colors.yellow;
    }

    String movingColor = d.iconColors!.moving!;
    String stopped = d.iconColors!.stopped!;
    String offlineColor = d.iconColors!.offline!;
    String engine = d.iconColors!.engine!;

    if (movingColor == d.iconColor) {
      color = Colors.green;
    } else if (stopped == d.iconColor) {
      color = Colors.yellow;
    } else if (offlineColor == d.iconColor) {
      color = Colors.red;
    } else if (engine == d.iconColor) {
      color = Colors.yellow;
    } else {
      color = Colors.black;
    }

    String iconArrow = "assets/images/arrow-red.png";
    bool arrow = false;

    if (d.iconType == "arrow") {
      arrow = true;
    } else {
      arrow = false;
    }

    if (movingColor == d.iconColor) {
      iconArrow = "assets/images/arrow-green.png";
    } else if (stopped == d.iconColor) {
      iconArrow = "assets/images/arrow-yellow.png";
    } else if (offlineColor == d.iconColor) {
      iconArrow = "assets/images/arrow-red.png";
    } else if (engine == d.iconColor) {
      iconArrow = "assets/images/arrow-yellow.png";
    } else {
      iconArrow = "assets/images/arrow-red.png";
    }

    Color battery = Colors.red;
    Color ignition = Colors.red;

    if (d.sensors != null && d.sensors!.isNotEmpty) {
      d.sensors!.forEach((sensor) {
        if (sensor["type"] == "logical") {
          if (sensor["name"] == "charging" && sensor["value"] != "Off") {
            battery = Colors.green;
          }
          if (sensor["name"] == "Charging" && sensor["value"] != "Off") {
            battery = Colors.green;
          }
        }
        if (sensor["type"] == "ignition") {
          if (sensor["value"].toString().toLowerCase() != "off") {
            ignition = Colors.green;
          }
        }
        if (sensor["type"] == "engine") {
          if (sensor["value"].toString().toLowerCase() != "off") {
            ignition = Colors.green;
          }
        }
        if (sensor["type"] == "acc") {
          if (sensor["value"].toString().toLowerCase() != "off") {
            ignition = Colors.green;
          }
        }
        if (sensor["type"] == "battery") {
          if ((sensor["scale_value"] ?? 0) > 2) {
            battery = Colors.green;
          }
        }
      });
    }

    return GestureDetector(
      onTap: () {
        device = d;
        if (device!.deviceData!.active.toString() == "1") {
          _selectedDeviceId = d.id!;
          setState(() {
            streetView = true;
            slidingPanelHeight = 130;
            polylineCoordinates.clear();
            d.tail!.forEach((tail) {
              polylineCoordinates.add(LatLng(double.parse(tail.lat.toString()), double.parse(tail.lng.toString())));
            });
            if (device!.lat != null) {
              _animatedMapMove(LatLng(double.parse(device!.lat.toString()), double.parse(device!.lng.toString())), 16);
            }
            _drawerKey.currentState!.closeDrawer();
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(("deviceInactive").tr)),
          );
        }
      },
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 4, horizontal: 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.12),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              height: 60.0,
              width: 4.0,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12.0),
                  bottomLeft: Radius.circular(12.0),
                ),
              ),
            ),
            SizedBox(width: 2),
            Transform.scale(
              scale: 0.75,
              child: Checkbox(
                checkColor: Colors.white,
                fillColor: MaterialStateProperty.resolveWith<Color>((Set<MaterialState> states) {
                  if (states.contains(MaterialState.selected)) {
                    return color;
                  }
                  return Colors.grey.shade300;
                }),
                value: d.deviceData!.active.toString() == "1" ? true : false,
                shape: CircleBorder(),
                onChanged: (bool? value) {
                  setState(() {
                    removeMarker(value, d);
                  });
                },
              ),
            ),
            SizedBox(width: 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    d.name!,
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 11,
                        color: Colors.grey[500],
                      ),
                      SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          d.time!,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: 3),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: Colors.grey[100],
                border: Border.all(
                  color: color.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    d.speed.toString(),
                    style: TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    d.distanceUnitHour!,
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 4),
            Container(
              padding: EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: arrow
                  ? Image.asset(iconArrow, width: 20, height: 20)
                  : CachedNetworkImage(
                      progressIndicatorBuilder: (context, url, progress) => SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          value: progress.progress,
                          strokeWidth: 2,
                        ),
                      ),
                      key: Key("$SERVER_URL/" + d.icon!.path!),
                      imageUrl: "$SERVER_URL/" + d.icon!.path!,
                      width: 20,
                      height: 20,
                    ),
            ),
            SizedBox(width: 4),
          ],
        ),
      ),
    );



















    // Row(
            //   children: [
            //     Icon(Icons.mediation, size: 20, color: color),
            //     Text(status.toString(), style: const TextStyle(fontSize: 10),),
            //   ],
            // ),


  }

  void removeMarker(val, DeviceItem device) async {
    _showProgress(true);
    if (val) {
      Map<String, String> requestBody = <String, String>{'id': device.id.toString(), 'active': "1"};
      APIService.activateDevice(requestBody).then((value) => {
            dataController.getDevices(),
            setState(() {
              _showProgress(false);
              _markers.removeWhere((m) => m.key == Key(device.id.toString()));
              superclusterImmutableController.replaceAll(_markers);
            }),
          });
    } else {
      Map<String, String> requestBody = <String, String>{'id': device.id.toString(), 'active': "0"};
      APIService.activateDevice(requestBody).then((value) => {
            dataController.getDevices(),
            setState(() {
              _showProgress(false);
              _markers.removeWhere((m) => m.key == Key(device.id.toString()));
              superclusterImmutableController.replaceAll(_markers);
            }),
          });
    }
  }

  Future<void> _showProgress(bool status) async {
    if (status) {
      return showDialog<void>(
        context: context,
        barrierDismissible: true, // user must tap button!
        builder: (BuildContext context) {
          return AlertDialog(
            content: new Row(
              children: [
                CircularProgressIndicator(),
                Container(margin: EdgeInsets.only(left: 5), child: Text(('sharedLoading').tr)),
              ],
            ),
          );
        },
      );
    } else {
      Navigator.pop(context);
    }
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
                          Icons.play_circle_rounded,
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
                          _buildReportRadioOption(
                            context,
                            setState,
                            0,
                            ('reportToday').tr,
                            Icons.today_rounded,
                          ),
                          SizedBox(height: 6),
                          _buildReportRadioOption(
                            context,
                            setState,
                            1,
                            ('reportYesterday').tr,
                            Icons.calendar_today_rounded,
                          ),
                          SizedBox(height: 6),
                          _buildReportRadioOption(
                            context,
                            setState,
                            2,
                            ('reportThisWeek').tr,
                            Icons.date_range_rounded,
                          ),
                          SizedBox(height: 6),
                          _buildReportRadioOption(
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
                                        child: _buildReportDateTimeButton(
                                          context,
                                          setState,
                                          formatReportDate(_selectedFromDate),
                                          Icons.calendar_today_rounded,
                                          () => _selectFromDate(context, setState),
                                        ),
                                      ),
                                      SizedBox(width: 6),
                                      Expanded(
                                        child: _buildReportDateTimeButton(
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
                                        child: _buildReportDateTimeButton(
                                          context,
                                          setState,
                                          formatReportDate(_selectedToDate),
                                          Icons.calendar_today_rounded,
                                          () => _selectToDate(context, setState),
                                        ),
                                      ),
                                      SizedBox(width: 6),
                                      Expanded(
                                        child: _buildReportDateTimeButton(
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

  Widget _buildReportRadioOption(BuildContext context, StateSetter setState, int value, String label, IconData icon) {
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

  Widget _buildReportDateTimeButton(BuildContext context, StateSetter setState, String text, IconData icon, VoidCallback onPressed) {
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

  Widget addressLoad(String lat, lng) {
    return FutureBuilder<String>(
        future: APIService.getGeocoderAddress(lat, lng),
        builder: (context, AsyncSnapshot<String> snapshot) {
          if (snapshot.hasData) {
            return Text(
              snapshot.data!.replaceAll('"', ''),
              style: TextStyle(color: Colors.grey, fontFamily: "Popins", fontSize: 11),
            );
          } else {
            return Container(
              child: Text("..."),
            );
          }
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
      toTime = "00:00:00";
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
      toTime = "00:00:00";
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
      toTime = "00:00:00";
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

      if (_selectedFromTime.minute < 10) {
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
      Navigator.pushNamed(context, "/reportList",
          arguments: ReportArguments(device!.id!, fromDate, fromTime, toDate, toTime, device!.name!, 0));
    } else {
      Navigator.pushNamed(context, "/playback",
          arguments: ReportArguments(device!.id!, fromDate, fromTime, toDate, toTime, device!.name!, 0));
    }
  }

  // Método auxiliar para los botones de acción
  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.3), width: 1),
            ),
            child: m.Icon(icon, color: color, size: 28),
          ),
          SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // Método auxiliar para las tarjetas de información
  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 2),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: m.Icon(icon, color: color, size: 18),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[600],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  // Método auxiliar para la información del conductor
  Widget _buildDriverInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required double fontWidth,
  }) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.purple.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: m.Icon(icon, color: Colors.purple, size: 16),
        ),
        SizedBox(width: 10),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: fontWidth * 26,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
              ),
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: fontWidth * 26,
                    color: Colors.black87,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class Choice {
  const Choice({required this.title, required this.icon});

  final String title;
  final IconData icon;
}
