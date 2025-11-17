import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:gpspro/arguments/ReportArguments.dart';
import 'package:gpspro/model/PlayBackRoute.dart';
import 'package:gpspro/services/APIService.dart';
import 'package:gpspro/theme/CustomColor.dart';


class ReportSummaryViewPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => new _ReportSummaryViewPageState();
}

class _ReportSummaryViewPageState extends State<ReportSummaryViewPage> {
  ReportArguments? args;
  StreamController<int>? _postsController;
  Timer? _timer;
  bool isLoading = true;

  String maxSpeed = "-";
  String totalDistance= "-";
  String moveDuration= "-";
  String stopDuration= "-";
  String fuelConsume= "-";
  List<PlayBackRoute> routeList = [];
  Map<String, String> addressMap = HashMap();

  @override
  void initState() {
    _postsController = new StreamController();
    getReport();
    super.initState();
  }

  String? getAddress(id, lat, lng) {
    String? address;
    if (lat != null) {
      APIService.getGeocoder(lat, lng).then((value) => {
        {
          addressMap.putIfAbsent(id.toString(), () => value.body),
          address = value.body,
          print(id.toString()),
          print(addressMap.keys),
          setState(() {}),
        }
      });
    } else {
      address = "Dirección no encontrada";
    }
    return address;
  }

  getReport() {
    _timer = new Timer.periodic(Duration(milliseconds: 1000), (timer) {
      if (args != null) {
        _timer!.cancel();
        APIService.getHistory(args!.id.toString(), args!.fromDate, args!.fromTime,
            args!.toDate, args!.toTime)
            .then((value) {
          if (value == null) {
            setState(() {
              isLoading = false;
            });
            return;
          }
          
          totalDistance = value.distance_sum ?? "-";
          maxSpeed= value.top_speed ?? "-";
          moveDuration=  value.move_duration ?? "-";
          stopDuration =   value.stop_duration ?? "-";
          fuelConsume = value.fuel_consumption ?? "0";

          if (value.items != null) {
            value.items!.forEach((el) {
            if(el['time'] != null ) {
              PlayBackRoute rt = PlayBackRoute();
              rt.time = el['time'];
              rt.show = el['show'];
              rt.left = el['left'];
              rt.distance = el['distance'];
              rt.engine_hours = el['engine_hours'];
              rt.fuel_consumption = el['fuel_consumption'];
              rt.top_speed = el['top_speed'];
              rt.average_speed = el['average_speed'];
              //rt.engine_idle = el['engine_idle'];
              rt.status = el['status'];

              var element = el['items'].first;
                if (element['latitude'] != null) {
                  rt.device_id =
                      element['device_id'].toString();
                  rt.longitude =
                      element['longitude'].toString();
                  rt.latitude =
                      element['latitude'].toString();
                  rt.speed = element['speed'];
                  rt.course = element['course'].toString();
                  rt.raw_time =
                      element['raw_time'].toString();
                  rt.speedType = "kph";
                  rt.id = element["id"].toString();
                }
              routeList.add(rt);
            }
          });
          }
          
          _postsController!.add(1);
          if (mounted) {
            setState(() {
              isLoading = false;
            });
          }
        }).catchError((error) {
          print("Error getting report: $error");
          if (mounted) {
            setState(() {
              isLoading = false;
            });
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _postsController?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    args = ModalRoute.of(context)?.settings.arguments as ReportArguments;

    return Scaffold(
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
      body: StreamBuilder<int>(
          stream: _postsController!.stream,
          builder: (BuildContext context, AsyncSnapshot<int> snapshot) {
            if (snapshot.hasData) {
              return Column(
                children: [
                  reportRowSummary(),
                  Expanded(child: loadReport()),
                ],
              );
            } else if (isLoading) {
              return Center(
                child: CircularProgressIndicator(),
              );
            } else {
              return Center(
                child: Text(('noData').tr),
              );
            }
          }),
    );
  }

  Widget loadReport() {
    return ListView.builder(
      itemCount: routeList.length,
      itemBuilder: (context, index) {
        final trip = routeList[index];
        return GestureDetector(
          onTap: () {
            // String fromDate = formatInvalidDate(trip.show.toString());
            // String toDate = formatInvalidDate(trip.left.toString());
            // String fromTime = formatInvalidTime(trip.show.toString());
            // String toTime = formatInvalidTime(trip.left.toString());
            //
            // Navigator.pushNamed(context, "/playback",
            //     arguments: ReportArguments(
            //         int.parse(trip.device_id),
            //         fromDate,
            //         fromTime,
            //         toDate,
            //         toTime,
            //         args.name,
            //         0));
          },
          child: reportRow(trip),
        );
      },
    );
  }

  Widget reportRowSummary() {
    return Container(
      margin: EdgeInsets.all(12),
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
        padding: EdgeInsets.all(16),
        child: Column(
          children: <Widget>[
            _buildSummaryRow(Icons.route_rounded, ("positionDistance").tr, totalDistance, Color(0xFF1976D2)),
            Divider(height: 24, color: Colors.grey[200]),
            _buildSummaryRow(Icons.speed_rounded, ("topSpeed").tr, maxSpeed, Color(0xFFFB8C00)),
            Divider(height: 24, color: Colors.grey[200]),
            _buildSummaryRow(Icons.timelapse_rounded, ("moveDuration").tr, moveDuration, Color(0xFF43A047)),
            Divider(height: 24, color: Colors.grey[200]),
            _buildSummaryRow(Icons.pause_circle_outline_rounded, ("stopDuration").tr, stopDuration, Color(0xFFE53935)),
            Divider(height: 24, color: Colors.grey[200]),
            _buildSummaryRow(Icons.local_gas_station_rounded, ("fuel").tr, fuelConsume, Color(0xFF8E24AA)),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: Colors.grey[700],
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget reportRow(PlayBackRoute t) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon indicator
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: t.status == 2 
                    ? Colors.grey[100] 
                    : Color(0xFF43A047).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                t.status == 2 
                    ? Icons.local_parking_outlined 
                    : Icons.drive_eta_rounded,
                color: t.status == 2 
                    ? Colors.grey[600] 
                    : Color(0xFF43A047),
                size: 22,
              ),
            ),
            SizedBox(width: 12),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date and time
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          t.show ?? "-",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      if (t.time != null && t.time!.isNotEmpty)
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: CustomColor.primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            t.time!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: CustomColor.primaryColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 8),
                  // Address
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: addressMap[t.id.toString()] != null
                            ? Text(
                                addressMap[t.id.toString()]!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              )
                            : GestureDetector(
                                onTap: () {
                                  getAddress(t.id.toString(), t.latitude, t.longitude);
                                  if (mounted) setState(() {});
                                },
                                child: Text(
                                  ("address").tr,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: CustomColor.primaryColor,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

}
