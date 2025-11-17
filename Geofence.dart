import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:gpspro/model/LatLngModel.dart';
import 'package:gpspro/model/User.dart';
import 'package:gpspro/theme/CustomColor.dart';
import 'package:gpspro/ui/custom_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'GeofenceList.dart';

class GeofencePage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => new _GeofencePageState();
}

class _GeofencePageState extends State<GeofencePage> {
  static FenceArguments? args;
  Completer<GoogleMapController> _controller = Completer();
  GoogleMapController? mapController;
  MapType _currentMapType = MapType.normal;
  bool _trafficEnabled = false;
  Color _trafficButtonColor = CustomColor.primaryColor;
  Timer? _timer;
  Set<Marker> _markers = Set<Marker>();
  Set<Circle> _circles = Set<Circle>();
  double _valRadius = 500;
  double _valRadiusMax = 10000;
  bool addFenceVisible = false;
  bool deleteFenceVisible = false;
  bool addClicked = false;
  final TextEditingController _fenceName = new TextEditingController();
  LatLng? _position;
  SharedPreferences? prefs;
  User? user;
  String? deleteFenceId;
  bool isLoading = false;

  Marker? newFenceMarker;
  List<LatLng> polylineCoordinates = [];
  Map<PolylineId, Polyline> polylines = {};

  @override
  initState() {
    super.initState();
    getFences();
  }

  void getFences() async {
    _markers = Set<Marker>();
    _circles = Set<Circle>();

    _timer = new Timer.periodic(Duration(seconds: 1), (timer) {
      if (args != null) {
        timer.cancel();
        if (args!.fenceModel!.type != "polygon") {
          setState(() {
            _myPainterToBitmap(args!.fenceModel!.name!, "marker").then((BitmapDescriptor bitmapDescriptor) {
              _markers.add(Marker(
                markerId: MarkerId(args!.fenceModel!.id.toString()),
                position: new LatLng(
                    double.parse(args!.fenceModel!.center['lat'].toString()), double.parse(args!.fenceModel!.center['lng'].toString())),
                icon: bitmapDescriptor,
                onTap: () {
                  mapController!.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(
                      target: new LatLng(double.parse(args!.fenceModel!.center['lat'].toString()),
                          double.parse(args!.fenceModel!.center['lng'].toString())),
                      zoom: 12)));
                  deleteFenceVisible = true;
                  deleteFenceId = args!.fenceModel!.id;
                },
              ));
            });
          });
          _updateCircle(args!.fenceModel!.id, args!.fenceModel!.center['lat'].toString(), args!.fenceModel!.center['lng'].toString(),
              args!.fenceModel!.radius);
        } else {
          Iterable list = jsonDecode(args!.fenceModel!.coordinates);

          List<LatLngModel> latLngList = list.map((model) => LatLngModel.fromJson(model)).toList();
          CameraPosition cPosition = CameraPosition(
            target: LatLng(latLngList.first.lat!, latLngList.first.lng!),
            zoom: 14,
          );
          mapController!.moveCamera(CameraUpdate.newCameraPosition(cPosition));
          latLngList.forEach((element) {
            polylineCoordinates.add(new LatLng(element.lat!, element.lng!));
          });
          drawPolyline();
        }
      }
    });
  }

  void drawPolyline() async {
    PolylineId id = PolylineId("poly");
    Polyline polyline = Polyline(width: 6, polylineId: id, color: Colors.greenAccent, points: polylineCoordinates);
    polylines[id] = polyline;
    setState(() {});
  }

  void _updateCircle(id, lat, lng, radius) {
    CameraPosition cPosition = CameraPosition(
      target: LatLng(double.parse(lat), double.parse(lng)),
      zoom: 14,
    );

    mapController!.moveCamera(CameraUpdate.newCameraPosition(cPosition));

    setState(() {
      _circles.add(Circle(
          circleId: CircleId(id.toString()),
          fillColor: Color(0x40189ad3),
          strokeColor: Color(0),
          strokeWidth: 2,
          center: new LatLng(double.parse(lat), double.parse(lng)),
          radius: radius));
    });
  }

  Future<BitmapDescriptor> _myPainterToBitmap(String label, String icon) async {
    ui.PictureRecorder recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    CustomIcon myPainter = CustomIcon(label, icon);

    final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(fontSize: 30, color: Colors.black),
        ),
        textDirection: TextDirection.ltr);
    textPainter.layout();

    myPainter.paint(canvas, Size(textPainter.size.width + 30, textPainter.size.height + 25));
    final ui.Image image =
        await recorder.endRecording().toImage(textPainter.size.width.toInt() + 30, textPainter.size.height.toInt() + 25 + 50);
    final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    Uint8List data = byteData!.buffer.asUint8List();
    setState(() {});
    return BitmapDescriptor.fromBytes(data);
  }

  void check(CameraUpdate u, GoogleMapController c) async {
    c.animateCamera(u);
    mapController!.animateCamera(u);
    LatLngBounds l1 = await c.getVisibleRegion();
    LatLngBounds l2 = await c.getVisibleRegion();
    mapController!.animateCamera(CameraUpdate.zoomTo(4));
    if (l1.southwest.latitude == -90 || l2.southwest.latitude == -90) check(u, c);
  }

  void _onMapTypeButtonPressed() {
    setState(() {
      _currentMapType = _currentMapType == MapType.normal ? MapType.satellite : MapType.normal;
    });
  }

  void _trafficEnabledPressed() {
    setState(() {
      _trafficEnabled = _trafficEnabled == false ? true : false;
      _trafficButtonColor = _trafficEnabled == false ? CustomColor.primaryColor : Colors.green;
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  void addFenceMarker() {
    if (addClicked) {
      setState(() {
        _myPainterToBitmap(('newFence'), "marker").then((BitmapDescriptor bitmapDescriptor) {
          _markers.add(Marker(
            markerId: MarkerId("marker"),
            position: _position!,
            icon: bitmapDescriptor,
            anchor: Offset(0.5, 1),
            draggable: true,
            onDragEnd: (value) {},
          ));
          updateNewCircle(_valRadius);
          addFenceVisible = true;
          mapController!.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(target: _position!, zoom: 15)));
        });
      });
    }
  }

  void updateNewCircle(radius) {
    _circles = Set<Circle>();
    setState(() {
      _circles.add(Circle(
          circleId: CircleId("circle"),
          fillColor: Color(0x40189ad3),
          strokeColor: Color(0),
          strokeWidth: 2,
          center: _position!,
          radius: radius));
    });
  }

  void deleteFence() {
    _showProgress(true);
  }

  void submitFence() {
    _showProgress(true);
    String pos = "CIRCLE (" +
        _circles.first.center.latitude.toString() +
        " " +
        _circles.first.center.longitude.toString() +
        ", " +
        _valRadius.toString() +
        ")";
  }

  static final CameraPosition _initialRegion = CameraPosition(
    target: LatLng(0, 0),
    zoom: 3,
  );

  @override
  Widget build(BuildContext context) {
    args = ModalRoute.of(context)!.settings.arguments as FenceArguments;
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: Text(
          args!.fenceModel!.name!,
          style: TextStyle(
            color: CustomColor.primaryColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: IconThemeData(
          color: CustomColor.primaryColor,
        ),
      ),
      body: Stack(children: <Widget>[
        GoogleMap(
          mapType: _currentMapType,
          initialCameraPosition: _initialRegion,
          onTap: (pos) {
            _position = pos;
            addFenceMarker();
          },
          trafficEnabled: _trafficEnabled,
          myLocationButtonEnabled: false,
          myLocationEnabled: true,
          onMapCreated: (GoogleMapController controller) {
            _controller.complete(controller);
            mapController = controller;
            // CustomProgressIndicatorWidget().showProgressDialog(context,
            //     ('sharedLoading'));
            isLoading = true;
            getFences();
          },
          markers: _markers,
          circles: _circles,
          polylines: Set<Polyline>.of(polylines.values),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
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
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _onMapTypeButtonPressed,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.map_rounded,
                          color: CustomColor.primaryColor,
                          size: 24,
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
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _trafficEnabledPressed,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.traffic_rounded,
                          color: _trafficEnabled ? Colors.green : Colors.grey[600],
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  Widget addFenceControls() {
    return Positioned(
      bottom: 0,
      right: 0,
      left: 0,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          margin: EdgeInsets.all(15),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.all(Radius.circular(20)),
              boxShadow: <BoxShadow>[BoxShadow(blurRadius: 20, offset: Offset.zero, color: Colors.grey.withOpacity(0.5))]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              new Container(
                  width: MediaQuery.of(context).size.width * 0.95,
                  child: Row(
                    children: <Widget>[
                      Container(
                          width: MediaQuery.of(context).size.width * 0.90,
                          padding: EdgeInsets.all(5.0),
                          child: TextField(
                            controller: _fenceName,
                            decoration: new InputDecoration(labelText: ('fenceName').tr),
                          )),
                    ],
                  )),
              new Container(
                  width: MediaQuery.of(context).size.width * 0.97,
                  padding: EdgeInsets.all(5.0),
                  child: Row(
                    children: <Widget>[
                      Text(('radius').tr),
                      Container(
                          width: MediaQuery.of(context).size.width * 0.65,
                          child: Slider(
                            value: _valRadius,
                            onChanged: (newSliderValue) {
                              setState(() {
                                _valRadius = newSliderValue;
                                updateNewCircle(_valRadius);
                              });
                            },
                            min: 500,
                            max: _valRadiusMax,
                          )),
                      Text(
                        _valRadius.toStringAsFixed(0),
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  )),
              new Container(
                  padding: EdgeInsets.all(10.0),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: MediaQuery.of(context).size.width * 0.86,
                        child: ElevatedButton(
                            onPressed: () {
                              if (_fenceName.text.isNotEmpty) {
                                submitFence();
                              } else {
                                Fluttertoast.showToast(
                                    msg: ("enterFenceName"),
                                    toastLength: Toast.LENGTH_SHORT,
                                    gravity: ToastGravity.CENTER,
                                    timeInSecForIosWeb: 1,
                                    backgroundColor: Colors.green,
                                    textColor: Colors.white,
                                    fontSize: 16.0);
                              }
                            },
                            child: Text(('addGeofence').tr)),
                      ),
                    ],
                  )),
            ],
          ),
        ),
      ),
    );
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
}

class Choice {
  const Choice({this.title, this.icon});

  final String? title;
  final IconData? icon;
}
