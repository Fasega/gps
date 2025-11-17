import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:gpspro/model/Event.dart';
import 'package:gpspro/screens/Devices.dart';
import 'package:gpspro/screens/EventsList.dart';
import 'package:gpspro/screens/MapHome.dart';
import 'package:gpspro/screens/Settings.dart';
import 'package:gpspro/screens/dataController/DataController.dart';
import 'package:gpspro/services/APIService.dart';
import 'package:gpspro/theme/CustomColor.dart';
import 'package:line_icons/line_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'About.dart';

class HomePage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => new _HomeState();
}

class _HomeState extends State<HomePage> {
  int _selectedIndex = 2;
  bool first = true;
  SharedPreferences? prefs;
  String? email;
  String? password;
  Timer? _timer;
  DataController dataController = Get.put(DataController());
  int id = 0;

  @override
  initState() {
    checkPreference();
    super.initState();
  }

  void checkPreference() async {
    prefs = await SharedPreferences.getInstance();
    email = await prefs!.getString('email')!;
    password = await prefs!.getString('password')!;
  }

  @override
  Widget build(BuildContext context) {
    Future<bool> _onWillPop() async {
      return await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(("areYouSure").tr),
          content: Text(("doYouWantToExit").tr),
          actions: <Widget>[
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(("no").tr),
            ),
            ElevatedButton(
              onPressed: () => {SystemNavigator.pop()},
              /*Navigator.of(context).pop(true)*/
              child: Text(("yes").tr),
            ),
          ],
        ),
      );
    }

    return SafeArea(
      child: WillPopScope(
        onWillPop: _onWillPop,
        child: Scaffold(
          extendBody: true,
          bottomNavigationBar: Container(
            margin: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: CustomColor.primaryColor.withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 2,
                  offset: Offset(0, 5),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(LineIcons.car, 0, 'Vehículos'),
                _buildNavItem(LineIcons.bell, 1, 'Alertas'),
                _buildNavItem(LineIcons.map, 2, 'Mapa'),
                _buildNavItem(LineIcons.tools, 3, 'Ajustes'),
                _buildNavItem(LineIcons.info, 4, 'Info'),
              ],
            ),
          ),
          body: IndexedStack(
            index: _selectedIndex,
            children: <Widget>[
              DevicePage(),
              EventsListPage(),
              MapPage(),
              SettingsPage(),
              AboutPage(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, int index, String label) {
    bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
      },
      child: AnimatedContainer(
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 16 : 12,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isSelected 
              ? CustomColor.primaryColor 
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: CustomColor.primaryColor.withOpacity(0.4),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  )
                ]
              : [],
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 24,
              color: isSelected ? Colors.white : Colors.grey[600],
            ),
            if (isSelected) ...[
              SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
