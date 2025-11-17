import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:gpspro/screens/CommonMethod.dart';
import 'package:gpspro/services/APIService.dart';
import 'package:gpspro/theme/CustomColor.dart';
import 'package:shared_preferences/shared_preferences.dart';


class AddDevicePage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => new _AddPageState();
}

class _AddPageState extends State<AddDevicePage> {
  SharedPreferences? prefs;
  String selectedCategory = "Categories";
  final TextEditingController _name = new TextEditingController();
  final TextEditingController _identifier = new TextEditingController();

  bool isLoading = true;

  @override
  initState() {
    super.initState();
  }

  void addDevice() {
    _showProgress(true);
    Map<String, String> requestBody = <String, String>{
      'name': _name.text,
      'imei': _identifier.text,
      'icon_id': "54",
      'fuel_measurement_id': "1",
      'tail_length' : "5",
      'min_moving_speed':"6",
      'min_fuel_fillings':"10",
      'min_fuel_thefts':"10"
    };

    APIService.addDevice(requestBody).then((value) {
      print(value.body);
      Map<String, dynamic> list = json.decode(value.body);
      print(list);
      print(list["statusCode"]);
      if(list["statusCode"] == 400){
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(list["message"])),
        );
      }else{
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(("deviceAddedSuccessfully").tr)),
        );
      }
      showProgress(false, context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.white,
          title: Text(
            ('addDevice').tr,
            style: TextStyle(
              color: Color(0xFF1976D2),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
          iconTheme: IconThemeData(
            color: Color(0xFF1976D2),
          ),
        ),
        body: Container(
          padding: EdgeInsets.all(16.0),
          child: ListView(
            shrinkWrap: true,
            children: <Widget>[
              Column(
                children: <Widget>[_buildTextFields()],
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextFields() {
    return Container(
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
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Color(0xFF1976D2).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.add_circle_outline_rounded,
                  color: Color(0xFF1976D2),
                  size: 26,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ('addDevice').tr,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Ingresa los datos del nuevo dispositivo',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 24),
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: ('reportDeviceName').tr,
              labelStyle: TextStyle(color: Colors.grey[600]),
              prefixIcon: Icon(Icons.directions_car_rounded, color: Color(0xFF1976D2)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Color(0xFF1976D2), width: 2),
              ),
              filled: true,
              fillColor: Colors.grey[50],
            ),
          ),
          SizedBox(height: 16),
          TextField(
            controller: _identifier,
            decoration: InputDecoration(
              labelText: ('deviceIdentifier').tr,
              labelStyle: TextStyle(color: Colors.grey[600]),
              prefixIcon: Icon(Icons.qr_code_rounded, color: Color(0xFF1976D2)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Color(0xFF1976D2), width: 2),
              ),
              filled: true,
              fillColor: Colors.grey[50],
            ),
          ),
          SizedBox(height: 24),
          _buildButtons(),
        ],
      ),
    );
  }

  Widget _buildButtons() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: () {
          addDevice();
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Color(0xFF1976D2),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, size: 22),
            SizedBox(width: 8),
            Text(
              ('addDevice').tr,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // These functions can self contain any user auth logic required, they all have access to _email and _password

  Future<void> _showProgress(bool status) async {
    if (status) {
      return showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            content: Row(
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1976D2)),
                ),
                SizedBox(width: 20),
                Expanded(
                  child: Text(
                    ('sharedLoading').tr,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } else {
      Navigator.pop(context);
    }
  }
}

class CategoryModel {
  int id;
  String category;
  CategoryModel(this.id, this.category);
}
