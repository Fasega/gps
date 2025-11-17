import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:gpspro/arguments/StopArguments.dart';
import 'package:gpspro/model/PlayBackRoute.dart';
import 'package:gpspro/theme/CustomColor.dart';

class StopMapPage extends StatefulWidget {
  @override
  _StopMapPageState createState() => _StopMapPageState();
}

class _StopMapPageState extends State<StopMapPage> {
  StreamController<int>? _postsController;
  StopArguments? args;
  Timer? _timer;
  PlayBackRoute? pb;
  Set<Marker> _markers = {};
  GoogleMapController? _mapController;
  double _currentZoom = 16.0;

  @override
  void initState() {
    _postsController = StreamController();
    _timer = Timer.periodic(Duration(milliseconds: 1000), (timer) {
      if (args != null) {
        _timer!.cancel();
        addMarkers(args!.route);
      }
    });
    super.initState();
  }

  void addMarkers(PlayBackRoute pos) async {
    pb = pos;
    _postsController!.add(1);
    _markers.clear();
    _markers.add(Marker(
      markerId: MarkerId('1'),
      position: LatLng(double.parse(pb!.latitude!), double.parse(pb!.longitude!)),
    ));
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _postsController?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    args = ModalRoute.of(context)!.settings.arguments as StopArguments;
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: Text(
            args!.name,
            style: TextStyle(
              color: CustomColor.primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          iconTheme: IconThemeData(
            color: CustomColor.primaryColor,
          ),
        ),
        body: streamLoad(),
      ),
    );
  }

  Widget streamLoad() {
    return StreamBuilder<int>(
      stream: _postsController!.stream,
      builder: (BuildContext context, AsyncSnapshot<int> snapshot) {
        if (snapshot.hasData) {
          return loadMap();
        } else if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        } else {
          return Center(child: Text('noData'));
        }
      },
    );
  }

  Widget loadMap() {
    return Stack(
      children: <Widget>[
        GoogleMap(
          onMapCreated: (GoogleMapController controller) {
            _mapController = controller;
          },
          initialCameraPosition: CameraPosition(
            target: LatLng(double.parse(pb!.latitude!), double.parse(pb!.longitude!)),
            zoom: _currentZoom,
          ),
          markers: _markers,
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
        ),
        // Floating zoom buttons
        Positioned(
          right: 16,
          top: 16,
          child: Column(
            children: [
              _buildZoomButton(Icons.add_rounded, () => _zoomIn()),
              SizedBox(height: 8),
              _buildZoomButton(Icons.remove_rounded, () => _zoomOut()),
            ],
          ),
        ),
        pb != null ? bottomWindow() : Container()
      ],
    );
  }

  Widget _buildZoomButton(IconData icon, VoidCallback onTap) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: Icon(
              icon,
              color: CustomColor.primaryColor,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }

  void _zoomIn() {
    _currentZoom = _currentZoom + 1;
    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(double.parse(pb!.latitude!), double.parse(pb!.longitude!)),
          zoom: _currentZoom,
        ),
      ),
    );
  }

  void _zoomOut() {
    _currentZoom = _currentZoom - 1;
    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(double.parse(pb!.latitude!), double.parse(pb!.longitude!)),
          zoom: _currentZoom,
        ),
      ),
    );
  }

  Widget bottomWindow() {
    return Positioned(
      bottom: 16,
      left: 16,
      right: 16,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              margin: EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: <Widget>[
                  // Stop icon header
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.pause_circle_outline_rounded,
                      color: Colors.red[700],
                      size: 28,
                    ),
                  ),
                  SizedBox(height: 16),
                  // Info rows
                  _buildInfoRow(
                    Icons.speed_rounded,
                    "Velocidad",
                    "${pb!.speed ?? 0} km/h",
                    Color(0xFFFB8C00),
                  ),
                  SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.access_time_rounded,
                    "Hora",
                    pb!.show ?? "-",
                    Color(0xFF1976D2),
                  ),
                  SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.location_on_rounded,
                    "Coordenadas",
                    "Lat: ${pb!.latitude} Lng: ${pb!.longitude}",
                    Color(0xFFE53935),
                  ),
                ],
              ),
            ),
          ],
        ),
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
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
