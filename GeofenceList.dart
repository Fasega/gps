import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:gpspro/arguments/ReportArguments.dart';
import 'package:gpspro/model/GeofenceModel.dart';
import 'package:gpspro/model/PermissionModel.dart';
import 'package:gpspro/model/User.dart';
import 'package:gpspro/services/APIService.dart';
import 'package:gpspro/theme/CustomColor.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GeofenceListPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => new _GeofenceListPageState();
}

class _GeofenceListPageState extends State<GeofenceListPage> {
  static ReportArguments? args;
  Timer? _timer;
  bool addFenceVisible = false;
  bool deleteFenceVisible = false;
  bool addClicked = false;
  SharedPreferences? prefs;
  User? user;
  int? deleteFenceId;
  bool isLoading = false;
  List<Geofence> fenceList = [];
  List<int> selectedFenceList = [];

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
    getFences();
    setState(() {});
  }

  void removeFence(id) {
    _showProgress(true);
    APIService.deletePermission(args!.id, id).then((value) => {
          if (value.statusCode == 204)
            {
              fenceList.clear(),
              selectedFenceList.clear(),
              getFences(),
              setState(() {
                Fluttertoast.showToast(
                    msg: ("fenceDeleted"),
                    toastLength: Toast.LENGTH_SHORT,
                    gravity: ToastGravity.CENTER,
                    timeInSecForIosWeb: 1,
                    backgroundColor: Colors.green,
                    textColor: Colors.white,
                    fontSize: 16.0);
              }),
              _showProgress(false),
            }
          else
            {
              _showProgress(false),
            }
        });
  }

  void updateFence(id) {
    _showProgress(true);
    fenceList.clear();
    selectedFenceList.clear();
    GeofencePermModel permissionModel = new GeofencePermModel();
    permissionModel.deviceId = args!.id;
    permissionModel.geofenceId = id;

    var perm = json.encode(permissionModel);
    APIService.addPermission(perm.toString()).then((value) => {
          if (value.statusCode == 204)
            {
              fenceList.clear(),
              selectedFenceList.clear(),
              getFences(),
              Fluttertoast.showToast(
                  msg:("fenceAddedSuccessfully"),
                  toastLength: Toast.LENGTH_SHORT,
                  gravity: ToastGravity.CENTER,
                  timeInSecForIosWeb: 1,
                  backgroundColor: Colors.green,
                  textColor: Colors.white,
                  fontSize: 16.0),
              _showProgress(false),
            }
          else
            {
              _showProgress(false),
            }
        });
  }

  void getFences() async {
    _showProgress(true);
    //_timer = new Timer.periodic(Duration(seconds: 1), (timer) {
    if (args != null) {
      APIService.getGeoFences().then((value) => {
            // _timer.cancel(),
            if (value != null)
              {
                fenceList.addAll(value),
                _showProgress(false),
                setState(() {}),
              }
            else
              {
                isLoading = false,
                setState(() {}),
                _showProgress(false),
                Fluttertoast.showToast(
                    msg: ("noFence"),
                    toastLength: Toast.LENGTH_SHORT,
                    gravity: ToastGravity.CENTER,
                    timeInSecForIosWeb: 1,
                    backgroundColor: Colors.green,
                    textColor: Colors.white,
                    fontSize: 16.0)
              },
          });
    }
    // });
  }

  void deleteFence(id) {
    _showProgress(true);
    APIService.destroyGeofence(id).then((value) => {
      _showProgress(false),
      Navigator.of(context).pop(false),
      fenceList.clear(),
      selectedFenceList.clear(),
      getFences(),
      setState(() {
        Fluttertoast.showToast(
            msg:
            ("fenceDeleted"),
            toastLength: Toast.LENGTH_SHORT,
            gravity: ToastGravity.CENTER,
            timeInSecForIosWeb: 1,
            backgroundColor: Colors.green,
            textColor: Colors.white,
            fontSize: 16.0);
      }),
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
    args = ModalRoute.of(context)!.settings.arguments as ReportArguments;
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: Text(args!.name,
            style: TextStyle(
                color: CustomColor.primaryColor,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        iconTheme: IconThemeData(
          color: CustomColor.primaryColor,
        ),
        actions: <Widget>[
          Container(
            margin: EdgeInsets.only(right: 8),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  fenceList.clear();
                  getFences();
                },
                child: Container(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.refresh_rounded, size: 24),
                ),
              ),
            ),
          ),
          Container(
            margin: EdgeInsets.only(right: 12),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  Navigator.pushNamed(context, "/geofenceAdd",
                      arguments: FenceArguments(
                          fenceModel: Geofence(), deviceId: args!.id, name: args!.name));
                },
                child: Container(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.add_rounded, size: 24),
                ),
              ),
            ),
          ),
        ],
      ),
      body: fenceList.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.fence_rounded, size: 64, color: Colors.grey[400]),
                  SizedBox(height: 16),
                  Text(
                    ('noFence').tr,
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: EdgeInsets.all(16),
              itemCount: fenceList.length,
              itemBuilder: (context, index) {
                final fence = fenceList[index];
                return fenceCard(fence, context);
              }),
    );
  }

  Widget fenceCard(Geofence fence, BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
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
            Navigator.pushNamed(context, "/geofence",
                arguments: FenceArguments(
                    fenceModel: fence,
                    deviceId: args!.id,
                    name: args!.name));
          },
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.fence_rounded,
                    color: Colors.purple,
                    size: 26,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Text(
                    fence.name!,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: IconButton(
                    icon: Icon(Icons.delete_rounded, size: 20),
                    color: Colors.red,
                    onPressed: () {
                      deleteFenceConfirm(fence.id);
                    },
                    padding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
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
    }
  }

  Future<dynamic> deleteFenceConfirm(dynamic id) {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.warning_rounded, color: Colors.red, size: 24),
            ),
            SizedBox(width: 12),
            Text(
              ('delete').tr,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(
          ('areYouSure').tr,
          style: TextStyle(fontSize: 16),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              ('no').tr,
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () => {deleteFence(id)},
            child: Text(
              ('yes').tr,
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}


class FenceArguments extends Object {
  Geofence? fenceModel;
  int? deviceId;
  String? name;

  FenceArguments({this.fenceModel, this.deviceId, this.name});
}
