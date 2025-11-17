import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gpspro/arguments/ReportArguments.dart';
import 'package:gpspro/model/PlayBackRoute.dart';
import 'package:gpspro/services/APIService.dart';
import 'package:gpspro/util/Util.dart';
import 'package:flutter/material.dart' as m;


class ReportTripViewPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => new _ReportTripViewPageState();
}

class _ReportTripViewPageState extends State<ReportTripViewPage> {
  ReportArguments? args;
  late Timer _timer;
  var device;
  List<String> dates = [];

  List<String> fromDates = [];
  List<String> toDates = [];

  List<Widget> datesWidget =[];
  List<Widget> datesContainer =[];
  // late GoogleMapController mapController;
  // Completer<GoogleMapController> _controller = Completer();


  // List<LatLng> polylineCoordinates = [];
  // Map<PolylineId, Polyline> polylines = {};
  // Map<MarkerId, Marker>  _markers = {};
  double currentZoom = 16.0;

  String totalDistance = "0 Km";
  String maxSpeed = "-";
  String drivingHours = "0s";
  String stopDuration = "0s";
  String fuel = "-";

  String? sFromDate;
  String? sToDate;
  String? sFromTime;
  String? sToTime;
  List<PlayBackRoute> mapRouteList = [];
  List<PlayBackRoute> addressRouteList = [];
  List<PlayBackRoute> tripList = [];

  bool isLoading = true;
  bool markerVisible = true;
  double pinPillPosition = -220;

  List<bool> expansionStates = [];

  @override
  void initState() {
    super.initState();
    getDevice();
    generateDates();
  }

  void generateDates(){
    DateTime current = DateTime.now();
    String dayCon = Util.historyTabTime(current.toString());
    dates.add(dayCon);
    fromDates.add(Util.formatDateReport(current.toString()));
    toDates.add(Util.formatDateReport(current.toString()));
    datesWidget.add(
        new Tab(
          child: Container(
              padding: EdgeInsets.only(left: 20, right: 20, top: 5),
              child:Column(children: [
                Text(dayCon),
              ],)),
        )
    );
    for (var i = 1; i < 29; i++) {
      final date = current.subtract(Duration(days: i));
      String dayCon = Util.historyTabTime(date.toString());
      dates.add(dayCon);
      fromDates.add(Util.formatDateReport(date.toString()));
      toDates.add(Util.formatDateReport(date.toString()));
      datesWidget.add(
          new Tab(
            child: Container(
                padding: EdgeInsets.only(left: 20, right: 20, top: 5),
                child:Column(children: [
                  Text(dayCon),
                ],)),
          )
      );
    }
    setState(() {

    });
  }

  void getDevice(){
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (args != null) {
        timer.cancel();
        setState(() {
         // device = args!.device;
          getTrip("","","","");
        });
      }
    });
  }

  void getTrip(String fromDate, String fromTime, String toDate, String toTime){

    setState(() {
      totalDistance = "-";
      maxSpeed= "-";
      drivingHours=  "-";
      stopDuration = "-";
      fuel = "-";
      // _markers.clear();
      // polylines.clear();
      // polylineCoordinates.clear();
    });
    if(fromDate.isEmpty) {
      DateTime current = DateTime.now();

      String month;
      String dayFrom;
      String dayTo;
      if (current.month < 10) {
        month = "0${current.month}";
      } else {
        month = current.month.toString();
      }

      int currentDay = current.day;

      int dayCon = current.day + 1;
      if (dayCon < 10) {
        dayTo = "0$dayCon";
      } else {
        dayTo = dayCon.toString();
      }

      if (current.day < 10) {
        dayFrom = "0$currentDay";
      } else {
        dayFrom = currentDay.toString();
      }
      var start = DateTime.parse("${current.year}-"
          "$month-"
          "$dayFrom "
          "00:00:00");

      var end = DateTime.parse("${current.year}-"
          "$month-"
          "$dayTo "
          "00:00:00");

      fromDate = Util.formatDateReport(start.toString());
      toDate = Util.formatDateReport(end.toString());
      fromTime = Util.formatTimeReport(start.toString());
      toTime = Util.formatTimeReport(end.toString());

    }

    sFromDate = fromDate;
    sFromTime= fromTime;
    sToTime = toTime;
    sToDate = toDate;


    APIService.getHistory(
        args!.id.toString(), fromDate, fromTime, toDate, toTime)
        .then((value) async{
      if(value != null) {
        totalDistance = value.distance_sum ?? "-";
        maxSpeed = value.top_speed ?? "-";
        drivingHours = value.move_duration ?? "-";
        stopDuration = value.stop_duration ?? "-";
        fuel = value.fuel_consumption ?? "-";


        if (value.items != null) {
          value.items!.forEach((el) {
            if (el['time'] != null) {
              PlayBackRoute rt = PlayBackRoute();
              rt.time = el['time'];
              rt.show = el['show'];
              rt.left = el['left'];
              rt.distance = el['distance'];
              rt.engine_hours = el['engine_hours'];
              rt.fuel_consumption = el['fuel_consumption'];
              rt.top_speed = el['top_speed'];
              rt.average_speed = el['average_speed'];
              rt.status = el['status'];
              rt.all_data = el['items'];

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
              expansionStates.add(false);
              tripList.add(rt);
            }
          });
        }

        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
      }else{
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
      }
    }).catchError((error) {
      print("Error getting trip: $error");
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if(ModalRoute.of(context)!.settings.arguments != null) {
      args = ModalRoute
          .of(context)!
          .settings
          .arguments as ReportArguments;
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          args!.name,
          style: TextStyle(
            color: Color(0xFF1976D2),
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: IconThemeData(
          color: Color(0xFF1976D2),
        ),
      ),
      body:  customTabs() ,
    );
  }

  Widget customTabs(){

    return
      Container(
          height: MediaQuery.of(context).size.height / 1.12,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: DefaultTabController(
                  length: dates.length,
                  child: Scaffold(
                    appBar: PreferredSize(
                      preferredSize:
                      m.Size.fromHeight(50.0),
                      child: AppBar(
                        backgroundColor: Colors.white,
                        elevation: 2,
                        centerTitle: true,
                        flexibleSpace: SafeArea(
                          child: Container(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 8, right: 0.0, left: 0.0),
                              child: TabBar(
                                onTap: (value){
                                  isLoading = true;
                                  mapRouteList.clear();
                                  addressRouteList.clear();
                                  tripList.clear();
                                  expansionStates.clear();
                                  getTrip(fromDates[value], "00:00:00", toDates[value], "23:59:59");
                                },
                                indicatorColor: Color(0xFF1976D2),
                                indicatorWeight: 3,
                                isScrollable: true,
                                labelColor: Color(0xFF1976D2),
                                padding: EdgeInsets.zero,
                                indicatorPadding: EdgeInsets.zero,
                                labelPadding: EdgeInsets.symmetric(horizontal: 16),
                                labelStyle: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                                unselectedLabelColor: Colors.grey[600],
                                unselectedLabelStyle: TextStyle(
                                  fontWeight: FontWeight.normal,
                                  fontSize: 13,
                                ),
                                indicatorSize: TabBarIndicatorSize.label,
                                tabs: datesWidget,
                              ),
                            ),
                          ),
                        ),
                        automaticallyImplyLeading: false,
                      ),
                    ),
                    body:!isLoading ? tripView(): Center(child: CircularProgressIndicator(),),
                  ),
                ),
              ),
            ],
          ));
  }

  Widget tripView(){
    return ListView.builder(
      itemCount: tripList.length,
      itemBuilder: (context, index) {
        final trip = tripList[index];
        return GestureDetector(
          onTap: () {
            // Navigator.pushNamed(context, "/playback",
            //     arguments: ReportArguments(
            //         int.parse(trip.device_id!),
            //         fromDate,
            //         fromTime,
            //         toDate,
            //         toTime,
            //         args!.name,
            //         0));
          },
          child: tripRow(trip, index),
        );
      },
    );
  }

  Widget addressLoad(String lat, lng){
    return FutureBuilder<String>(
        future: APIService.getGeocoderAddress(lat, lng),
        builder: (context, AsyncSnapshot<String> snapshot) {
          if (snapshot.hasData) {
            return Text(snapshot.data!.replaceAll('"', ''), style: TextStyle(
                color: Colors.black,
                fontFamily: "Popins",
                fontSize: 11),);
          } else {
            return Container(child: Text("..."),);
          }
        }
    );
  }

  Widget tripRow(PlayBackRoute t, int index) {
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
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          onExpansionChanged: (value) {
            setState(() {
              expansionStates[index] = value;
            });
          },
          tilePadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          childrenPadding: EdgeInsets.only(left: 12, right: 12, bottom: 12),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: index == 0
                  ? Colors.grey[100]
                  : t.status == 1
                      ? Color(0xFF1976D2).withOpacity(0.1)
                      : Colors.grey[100],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: index == 0
                  ? Text(
                      'P',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    )
                  : t.status == 1
                      ? Icon(Icons.directions_car_rounded,
                          color: Color(0xFF1976D2), size: 22)
                      : Text(
                          'P',
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
            ),
          ),
          title: t.status == 1 ? _buildMovingTitle(t) : _buildParkedTitle(t),
          children: expansionStates[index]
              ? _buildExpandedContent(t)
              : [],
        ),
      ),
    );
  }

  Widget _buildMovingTitle(PlayBackRoute t) {
    String startTime = t.show != null ? Util.formatOnlyTime(t.show!) : "-";
    String endTime = t.left != null ? Util.formatOnlyTime(t.left!) : "-";
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$startTime - $endTime",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            _buildTripChip(Icons.timelapse_rounded, t.time ?? "-", Color(0xFF43A047)),
            _buildTripChip(Icons.straighten_rounded, "${t.distance} km", Color(0xFF1976D2)),
            _buildTripChip(Icons.speed_rounded, "${t.top_speed} km/h", Color(0xFFFB8C00)),
          ],
        ),
      ],
    );
  }

  Widget _buildParkedTitle(PlayBackRoute t) {
    String startTime = t.show != null ? Util.formatOnlyTime(t.show!) : "-";
    String endTime = t.left != null ? Util.formatOnlyTime(t.left!) : "-";
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$startTime - $endTime",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            _buildTripChip(Icons.timelapse_rounded, t.time ?? "-", Color(0xFF43A047)),
            _buildTripChip(Icons.lock_rounded, "${t.engine_hours} min", Color(0xFF1976D2)),
          ],
        ),
        SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.location_on_rounded, size: 14, color: Colors.grey[600]),
            SizedBox(width: 6),
            Expanded(
              child: addressLoad(t.latitude!, t.longitude!),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTripChip(IconData icon, String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildExpandedContent(PlayBackRoute t) {
    return [
      Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            for (var i = 0; i < t.all_data.length; i++)
              Padding(
                padding: EdgeInsets.only(bottom: i < t.all_data.length - 1 ? 8 : 0),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Color(0xFF1976D2),
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      Util.formatOnlyTime(t.all_data[i]['time']),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(width: 12),
                    Icon(Icons.straighten_rounded, size: 14, color: Color(0xFF1976D2)),
                    SizedBox(width: 4),
                    Text(
                      "${t.distance} km",
                      style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                    ),
                    SizedBox(width: 12),
                    Icon(Icons.speed_rounded, size: 14, color: Color(0xFFFB8C00)),
                    SizedBox(width: 4),
                    Text(
                      "${t.top_speed} km/h",
                      style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ];
  }
}