import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:gpspro/arguments/ReportArguments.dart';
import 'package:gpspro/model/Alert.dart';
import 'package:gpspro/model/User.dart';
import 'package:gpspro/services/APIService.dart';
import 'package:gpspro/theme/CustomColor.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AlertListPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => new _AlertListPageState();
}

class _AlertListPageState extends State<AlertListPage> {
  static ReportArguments? args;
  //GoogleMapController? mapController;
  Timer? _timer;
  bool addFenceVisible = false;
  bool deleteFenceVisible = false;
  bool addClicked = false;
  SharedPreferences? prefs;
  User? user;
  int? deleteFenceId;
  bool isLoading = false;
  List<Alert> alertList = [];
  List<int> selectedFenceList = [];

 // Marker? newFenceMarker;

  @override
  initState() {
    super.initState();
    getUser();
  }

  getUser() async {
    prefs = await SharedPreferences.getInstance();
    String userJson = prefs!.getString("user")!;

    final parsed = json.decode(userJson);
    user = User.fromJson(parsed);
    getAlerts();
    setState(() {});
  }

  void removeAlert(Alert alert) {
    _showProgress(true);
    alertList.clear();
    selectedFenceList.clear();

    Map<String, String> requestBody = <String, String>{
      'id': alert.id.toString(),
      'active': "false"
    };
    APIService.activateAlert(requestBody).then((value) => {
      if (value.statusCode == 200)
        {
          getAlerts(),
          _showProgress(false),
        }
      else
        {
          _showProgress(false),
        }
    });
  }

  void activateAlert(Alert alert) {
    _showProgress(true);
    alertList.clear();
    selectedFenceList.clear();
    List devices = [];
    alert.devices!.join(',');
    Map<String, String> requestBody = <String, String>{
      'id': alert.id.toString(),
      'active': "true"
    };
    APIService.activateAlert(requestBody).then((value) => {
      if (value.statusCode == 200)
        {
          getAlerts(),
          _showProgress(false),
        }
      else
        {
          _showProgress(false),
        }
    });
  }

  void getAlerts() async {
    _showProgress(true);
    APIService.getAlertList().then((value) => {
      if (value != null)
        {
          alertList.addAll(value),
          _showProgress(false),
          setState(() {}),
        }
      else
        {
          isLoading = false,
          setState(() {}),
          _showProgress(false),
          Fluttertoast.showToast(
              msg: ("noData").tr,
              toastLength: Toast.LENGTH_SHORT,
              gravity: ToastGravity.CENTER,
              timeInSecForIosWeb: 1,
              backgroundColor: Colors.green,
              textColor: Colors.white,
              fontSize: 16.0)
        },
    });
  }

  @override
  void dispose() {
    super.dispose();
    if (_timer != null) {
      _timer!.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    args = ModalRoute.of(context)!.settings.arguments  as ReportArguments?;
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: Text(("alerts").tr,
            style: TextStyle(
                color: CustomColor.primaryColor,
                fontSize: 20,
                fontWeight: FontWeight.bold)),
        iconTheme: IconThemeData(
          color: CustomColor.primaryColor,
        ),
      ),
      body: alertList.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none_rounded,
                      size: 64, color: Colors.grey[400]),
                  SizedBox(height: 16),
                  Text(
                    ('noData').tr,
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: EdgeInsets.all(16),
              itemCount: alertList.length,
              itemBuilder: (context, index) {
                final fence = alertList[index];
                return fenceCard(fence, context);
              }),
    );
  }

  Widget fenceCard(Alert alert, BuildContext context) {
    bool isActive = alert.active.toString() == "1";
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive
              ? Colors.green.withOpacity(0.3)
              : Colors.grey.withOpacity(0.2),
          width: 1.5,
        ),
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
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: isActive
                    ? Colors.green.withOpacity(0.1)
                    : Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isActive
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_off_rounded,
                color: isActive ? Colors.green : Colors.orange,
                size: 26,
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alert.name!,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 4),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isActive
                          ? Colors.green.withOpacity(0.1)
                          : Colors.grey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isActive ? ('active').tr : ('inactive').tr,
                      style: TextStyle(
                        fontSize: 12,
                        color: isActive ? Colors.green : Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Transform.scale(
              scale: 0.9,
              child: Switch(
                value: isActive,
                activeColor: Colors.green,
                onChanged: (value) {
                  if (value) {
                    activateAlert(alert);
                  } else {
                    removeAlert(alert);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showProgress(bool status) {
    if (status) {
      return showDialog<void>(
        context: context,
        barrierDismissible: true, // user must tap button!
        builder: (BuildContext context) {
          return AlertDialog(
            content: new Row(
              children: [
                CircularProgressIndicator(),
                Container(
                    margin: EdgeInsets.only(left: 5),
                    child: Text(('sharedLoading').tr)),
              ],
            ),
          );
        },
      );
    } else {
      Navigator.pop(context);
      return Future.value();
    }
  }
}

class AlertArguments extends Object {
  Alert? alertModel;
  int? deviceId;
  String? name;

  AlertArguments({this.alertModel, this.deviceId, this.name});
}
