import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:gpspro/model/NotificationType.dart';
import 'package:gpspro/theme/CustomColor.dart';

class NotificationTypePage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => new _NotificationTypeState();
}

class _NotificationTypeState extends State<NotificationTypePage> {
  StreamController<int>? _postsController;
  List<NotificationTypeModel> notificationTypeList = [];
  bool isLoading = true;

  @override
  void initState() {
    _postsController = new StreamController();
    getNotificationList();
    super.initState();
  }

  void getNotificationList() {
    _postsController!.add(1);
    // APIService.getNotificationTypes().then((value) => {
    //       notificationTypeList.addAll(value),
    //       value.forEach((element) {
    //         _postsController.add(element);
    //       })
    //     });
    // notificationTypeList.sort((a, b) {
    //   return a.type.toLowerCase().compareTo(b.type.toLowerCase());
    // });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.white,
          title: Text(('notification').tr,
              style: TextStyle(
                  color: CustomColor.primaryColor,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
          iconTheme: IconThemeData(
            color: CustomColor.primaryColor,
          ),
        ),
        body: loadNotificationType());
  }

  Widget loadNotificationType() {
    return StreamBuilder<int>(
        stream: _postsController!.stream,
        builder: (BuildContext context, AsyncSnapshot<int> snapshot) {
          if (snapshot.hasData) {
            return loadNotifyTypes();
          } else if (isLoading) {
            return Center(
              child: CircularProgressIndicator(),
            );
          } else {
            return Center(
              child: Text(('noData').tr),
            );
          }
        });
  }

  Widget loadNotifyTypes() {
    if (notificationTypeList.isNotEmpty) {
      return ListView.builder(
          padding: EdgeInsets.all(16),
          scrollDirection: Axis.vertical,
          itemCount: notificationTypeList.length,
          itemBuilder: (context, index) {
            final notificationType = notificationTypeList[index];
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
              child: ListTile(
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: CustomColor.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.notifications_active_rounded,
                    color: CustomColor.primaryColor,
                    size: 26,
                  ),
                ),
                title: Text(
                  notificationType.type!,
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ),
            );
          });
    } else {
      return Center(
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
      );
    }
  }
}
