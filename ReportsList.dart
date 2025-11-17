import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:gpspro/arguments/ReportArguments.dart';
import 'package:gpspro/theme/CustomColor.dart';

class ReportListPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => new _ReportListPageState();
}

class _ReportListPageState extends State<ReportListPage> {
  static ReportArguments? args;

  Material Items(IconData icon, String heading, Color cColor) {
    return Material(
        color: Colors.white,
        elevation: 0,
        borderRadius: BorderRadius.circular(20.0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: InkWell(
            onTap: () {
              if (heading == ('generalInformation').tr) {
                Navigator.pushNamed(
                  context,
                  "/reportRoute",
                  arguments: ReportArguments(
                    args!.id,
                    args!.fromDate,
                    args!.fromTime,
                    args!.toDate,
                    args!.toTime,
                    args!.name,
                    1,
                  ),
                );
              } else if (heading == ('drivesAndStops').tr) {
                Navigator.pushNamed(
                  context,
                  "/reportEvent",
                  arguments: ReportArguments(
                    args!.id,
                    args!.fromDate,
                    args!.fromTime,
                    args!.toDate,
                    args!.toTime,
                    args!.name,
                    3,
                  ),
                );
              } else if (heading == ('reportEvents').tr) {
                Navigator.pushNamed(
                  context,
                  "/reportTrip",
                  arguments: ReportArguments(
                    args!.id,
                    args!.fromDate,
                    args!.fromTime,
                    args!.toDate,
                    args!.toTime,
                    args!.name,
                    8,
                  ),
                );
              } else if (heading == ('geofenceInOut').tr) {
                Navigator.pushNamed(
                  context,
                  "/reportStop",
                  arguments: ReportArguments(
                    args!.id,
                    args!.fromDate,
                    args!.fromTime,
                    args!.toDate,
                    args!.toTime,
                    args!.name,
                    7,
                  ),
                );
              } else if (heading == ('workHoursDaily').tr) {
                Navigator.pushNamed(
                  context,
                  "/reportSummary",
                  arguments: ReportArguments(
                    args!.id,
                    args!.fromDate,
                    args!.fromTime,
                    args!.toDate,
                    args!.toTime,
                    args!.name,
                    48,
                  ),
                );
              }
            },
            borderRadius: BorderRadius.circular(20.0),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          cColor,
                          cColor.withOpacity(0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    child: Icon(
                      icon,
                      color: Colors.white,
                      size: 35.0,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    heading,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ));
  }

  @override
  Widget build(BuildContext context) {
    args = ModalRoute.of(context)!.settings.arguments as ReportArguments?;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: Text(('reportDashboard').tr,
            style: TextStyle(
                color: CustomColor.primaryColor,
                fontSize: 20,
                fontWeight: FontWeight.bold)),
        iconTheme: IconThemeData(
          color: CustomColor.primaryColor,
        ),
      ),
      body: GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: 16.0,
        mainAxisSpacing: 16.0,
        padding: EdgeInsets.all(20.0),
        childAspectRatio: 0.95,
        children: <Widget>[
          Items(Icons.show_chart_rounded, ('generalInformation').tr, CustomColor.primaryColor),
          Items(Icons.info_outline_rounded, ('drivesAndStops').tr, Colors.orange),
          Items(Icons.timeline_rounded, ('reportEvents').tr, Colors.green),
          Items(Icons.block_rounded, ('geofenceInOut').tr, Colors.purple),
          Items(Icons.list_alt_rounded, ('workHoursDaily').tr, Colors.blue),
        ],
      ),
    );
  }
}
