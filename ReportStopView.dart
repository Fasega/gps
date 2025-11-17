import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:gpspro/arguments/ReportArguments.dart';
import 'package:gpspro/arguments/StopArguments.dart';
import 'package:gpspro/model/PlayBackRoute.dart';
import 'package:gpspro/services/APIService.dart';
import 'package:gpspro/theme/CustomColor.dart';


class ReportStopViewPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => new _ReportStopViewPageState();
}

class _ReportStopViewPageState extends State<ReportStopViewPage> {
  ReportArguments? args;
  StreamController<int>? _postsController;
  Timer? _timer;
  bool isLoading = true;

  List<PlayBackRoute> routeList = [];

  @override
  void initState() {
    _postsController = new StreamController();
    getReport();
    super.initState();
  }


  getReport() {
    _timer = new Timer.periodic(Duration(milliseconds: 1000), (timer) {
      if (args != null) {
        _timer!.cancel();
        APIService.getHistory(args!.id.toString(), args!.fromDate, args!.fromTime,
            args!.toDate, args!.toTime)
            .then((value) {
          if (value == null || value.items == null) {
            if (mounted) {
              setState(() {
                isLoading = false;
              });
            }
            return;
          }

          value.items!.forEach((el) {
            print(el['time']);
            if(el['time'] != null && el['engine_work'] == 0) {
              PlayBackRoute rt = PlayBackRoute();
              rt.time = el['time'];
              rt.show = el['show'];
              rt.left = el['left'];
              rt.distance = el['distance'];
              rt.engine_hours = el['engine_hours'];
              rt.fuel_consumption = el['fuel_consumption'];
              rt.top_speed = el['top_speed'];
              rt.average_speed = el['average_speed'];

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
                }
              routeList.add(rt);
            }
          });

          _postsController!.add(1);
          if (mounted) {
            setState(() {
              isLoading = false;
            });
          }
        }).catchError((error) {
          print("Error getting stops: $error");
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
              return loadReport();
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
          onTap: (){
            Navigator.pushNamed(context, "/stopMap",
                arguments: StopArguments(int.parse(trip.device_id!), args!.name, trip));
          },
          child: reportRow(trip),
        );
      },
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
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            // Icon with stop indicator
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
            // Start and End Time Row
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Color(0xFF43A047).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow_rounded, size: 14, color: Color(0xFF43A047)),
                            SizedBox(width: 4),
                            Text(
                              ("reportStartTime").tr,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF43A047),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        t.show ?? "-",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 20, color: Colors.grey[400]),
                SizedBox(width: 8),
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Color(0xFFE53935).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.stop_rounded, size: 14, color: Color(0xFFE53935)),
                            SizedBox(width: 4),
                            Text(
                              ("reportEndTime").tr,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFE53935),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        t.left ?? "-",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            // Divider
            Container(
              height: 1,
              color: Colors.grey[200],
            ),
            SizedBox(height: 16),
            // Duration and Fuel Info
            Row(
              children: [
                Expanded(
                  child: _buildInfoChip(
                    Icons.timelapse_rounded,
                    ("reportDuration").tr,
                    t.time ?? "-",
                    Color(0xFF1976D2),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: _buildInfoChip(
                    Icons.local_gas_station_rounded,
                    ("reportSpentFuel").tr,
                    t.fuel_consumption?.toString() ?? "-",
                    Color(0xFF8E24AA),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, String value, Color color) {
    return Container(
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[700],
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

}
