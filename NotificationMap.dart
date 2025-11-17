import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:gpspro/model/Event.dart';
import 'package:gpspro/screens/EventsList.dart';
import 'package:gpspro/services/APIService.dart';
import 'package:gpspro/theme/CustomColor.dart';
import 'package:latlong2/latlong.dart';


class NotificationMapPage extends StatefulWidget {
  @override
  _NotificationMapPageState createState() => _NotificationMapPageState();
}

class _NotificationMapPageState extends State<NotificationMapPage> with TickerProviderStateMixin {

  late final MapController _mapController;
  String mayLayer= "https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}";
  static ReportEventArgument? args;
  List<Marker> _markers = [];
  Timer? _timer;
  // PositionModel position;
  Event? event;

  @override
  void initState() {
    _mapController = MapController();
    getPosition();
    super.initState();
  }

  void getPosition() {
    _timer = new Timer.periodic(Duration(seconds: 1), (timer) {
      if (args != null) {
        _timer!.cancel();
        event = args!.event;
        addMarkers(args!.event);
      }
    });
  }

  void addMarkers(Event e) async {
    _animatedMapMove(LatLng(double.parse(e.latitude.toString()),
        double.parse(e.longitude.toString())), 16);
    _markers.add(
        Marker(
          width: 30.0,
          height: 30.0,
          key: Key(e.id.toString()),
          point:LatLng(double.parse(e.latitude.toString()),
              double.parse(e.longitude.toString())),
          child:
          //  new RotationTransition(
          //  turns: new AlwaysStoppedAnimation(double.parse(element.course.toString()) / 360),
          GestureDetector(
            onTap: (){
              setState(() {
                _animatedMapMove(LatLng(double.parse(e.latitude.toString()),
                    double.parse(e.longitude.toString())), 16);
              });
            },
            child: GestureDetector(
                child: Image.asset("images/alarm_event.png", width: 40, height: 40,)
            ),
          ),
        ));
    setState(() {});
  }

  void _animatedMapMove(LatLng destLocation, double destZoom) {
    // Create some tweens. These serve to split up the transition from one location to another.
    // In our case, we want to split the transition be<tween> our current map center and the destination.
    final _latTween = Tween<double>(
        begin: _mapController.center.latitude, end: destLocation.latitude);
    final _lngTween = Tween<double>(
        begin: _mapController.center.longitude, end: destLocation.longitude);
    final _zoomTween = Tween<double>(begin: _mapController.zoom, end: destZoom);

    // Create a animation controller that has a duration and a TickerProvider.
    var controller = AnimationController(
        duration: const Duration(milliseconds: 500), vsync: this);
    // The animation determines what path the animation will take. You can try different Curves values, although I found
    // fastOutSlowIn to be my favorite.
    Animation<double> animation =
    CurvedAnimation(parent: controller, curve: Curves.fastOutSlowIn);

    controller.addListener(() {
      _mapController.move(
          LatLng(_latTween.evaluate(animation), _lngTween.evaluate(animation)),
          _zoomTween.evaluate(animation));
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

  // static final CameraPosition _initialRegion = CameraPosition(
  //   target: LatLng(0, 0),
  //   zoom: 0,
  // );

  String address = "Mostrar dirección";

  String getAddress(lat, lng) {
    if (lat != null) {
      APIService.getGeocoder(lat, lng).then((value) => {
        {
          address = value.body,
          setState(() {}),
        }
      });
    } else {
      address = "Dirección no encontrada";
    }
    print(address);
    return address;
  }

  @override
  void dispose() {
    if (_timer!.isActive) {
      _timer!.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    args = ModalRoute.of(context)!.settings.arguments as ReportEventArgument;
    return SafeArea(
        child: Scaffold(
            appBar: AppBar(
              title: Text(args!.event.device_name!,
                  style: TextStyle(color: CustomColor.secondaryColor)),
              iconTheme: IconThemeData(
                color: CustomColor.secondaryColor, //change your color here
              ),
            ),
            //body: streamLoad()));
            body: loadMap()));
  }

  Widget loadMap() {
    return Stack(
      children: <Widget>[
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            zoom: 1,
            boundsOptions: FitBoundsOptions(
                padding: EdgeInsets.all(50)
            ),
            minZoom: 2,
            maxZoom: 18,
          ),
          children: [
            TileLayer(
                urlTemplate: mayLayer
            ),
            MarkerLayer(
              markers: _markers,
            )
          ],
        ),
        bottomWindow()
      ],
    );
  }

  Widget bottomWindow() {
    String result;

    return Positioned(
        bottom: 0,
        right: 0,
        left: 0,
        child: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: EdgeInsets.fromLTRB(10, 0, 10, 20),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.all(Radius.circular(20)),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                        blurRadius: 20,
                        offset: Offset(0, 4),
                        color: Colors.black.withOpacity(0.15))
                  ]),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  // Header con gradiente
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          CustomColor.primaryColor.withOpacity(0.8),
                          CustomColor.primaryColor.withOpacity(0.6)
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.notifications_active_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            args!.event.device_name!,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Contenido
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      children: [
                        // Mensaje del evento
                        _buildInfoRow(
                          Icons.event_note_rounded,
                          "Evento",
                          args!.event.message!,
                          CustomColor.primaryColor,
                        ),
                        
                        Divider(height: 20, thickness: 1, color: Colors.grey[200]),
                        
                        // Ubicación
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              address = "Procesando....";
                            });
                            getAddress(args!.event.latitude, args!.event.longitude);
                          },
                          child: Container(
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blue.withOpacity(0.2)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.location_on_rounded,
                                    color: Colors.blue,
                                    size: 18,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    address,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.blue[700],
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        
                        SizedBox(height: 12),
                        
                        // Velocidad y Hora
                        Row(
                          children: [
                            Expanded(
                              child: _buildInfoCard(
                                Icons.speed_rounded,
                                "Velocidad",
                                args!.event.speed.toString() + " Km/h",
                                Colors.orange,
                              ),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: _buildInfoCard(
                                Icons.access_time_rounded,
                                "Hora",
                                args!.event.time!,
                                Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )));
  }

  Widget _buildInfoRow(IconData icon, String label, String value, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(IconData icon, String label, String value, Color color) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: Colors.black87,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
