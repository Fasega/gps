import 'package:flutter/material.dart';
import 'package:flutter_phoenix/flutter_phoenix.dart';
import 'package:get/get.dart';
import 'package:gpspro/model/User.dart';
import 'package:gpspro/screens/dataController/DataController.dart';
import 'package:gpspro/services/APIService.dart';
import 'package:gpspro/theme/CustomColor.dart';
import 'package:gpspro/widgets/AlertDialogCustom.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsPage extends StatefulWidget {

  @override
  State<StatefulWidget> createState() => new _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  User? user;
  SharedPreferences? prefs;
  String? dropdownValue;

  //StreamController<Device> _postsController;
  bool isLoading = true;
  final TextEditingController _newPassword = new TextEditingController();
  final TextEditingController _retypePassword = new TextEditingController();

  String? email;
  String? expiration_date;

  int online = 0, offline = 0, unknown = 0;

  @override
  initState() {
    //_postsController = new StreamController();
    getUser();
    checkPreference();
    super.initState();
  }

  void checkPreference() async {
    prefs = await SharedPreferences.getInstance();

    if (prefs!.getString("language") != null) {
      if(prefs!.getString("language") == "es"){
        dropdownValue =  "Español";
      }else if(prefs!.getString("language") == "en"){
        dropdownValue =  "English";
      }else if(prefs!.getString("language") == "pt"){
        dropdownValue =  "Portugués";
      }else if(prefs!.getString("language") == "cn"){
        dropdownValue =  "Chinese";
      }
    }else{
      dropdownValue = "Español";
    }
  }

  getUser() async {
    APIService.getUserData().then((value) => {
          isLoading = false,
          user = value,
          email = value!.email,
          expiration_date = value.expiration_date,
          setState(() {})
        });
    setState(() {});
  }

  logout() async {
    // Desactivar token FCM antes de cerrar sesión
    await APIService.deactivateFCM();
    
    // Limpiar datos del DataController de GetX
    try {
      final dataController = Get.find<DataController>();
      dataController.clearAllData();
    } catch (e) {
      print("DataController no encontrado: $e");
    }
    
    // Limpiar todos los controladores de GetX
    Get.deleteAll(force: true);
    
    // Limpiar preferencias
    prefs!.clear();
    
    // Reiniciar app
    Phoenix.rebirth(context);
  }

  @override
  Widget build(BuildContext context) {
    if (user != null) {
      return Scaffold(
          backgroundColor: Colors.grey[50],
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.white,
            title: Text(('settings').tr,
                style: TextStyle(
                    color: CustomColor.primaryColor,
                    fontSize: 20,
                    fontWeight: FontWeight.bold)),
            iconTheme: IconThemeData(
              color: CustomColor.primaryColor,
            ),
          ),
          body: SingleChildScrollView(
            child: Column(
              children: <Widget>[
                SizedBox(height: 20),
                // Tarjeta de perfil moderna
                Container(
                  margin: EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        CustomColor.primaryColor,
                        CustomColor.primaryColor.withOpacity(0.8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: CustomColor.primaryColor.withOpacity(0.3),
                        blurRadius: 15,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.person_rounded,
                                size: 32,
                                color: CustomColor.primaryColor,
                              ),
                            ),
                            SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user!.email!.split('@')[0],
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    user!.email!,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.9),
                                      fontSize: 14,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: CustomColor.primaryColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            onPressed: () {
                              logout();
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.logout_rounded, size: 20),
                                SizedBox(width: 8),
                                Text(
                                  ("logout").tr,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 24),
                settings(),
              ],
            ),
          ));
    } else {
      return Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.white,
          title: Text(('settings').tr,
              style: TextStyle(color: CustomColor.primaryColor)),
          iconTheme: IconThemeData(
            color: CustomColor.primaryColor,
          ),
        ),
        body: Center(
          child: CircularProgressIndicator(
            color: CustomColor.primaryColor,
          ),
        ),
      );
    }
  }

  Widget settings() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          _buildSettingItem(
            icon: Icons.notifications_active_rounded,
            iconColor: Colors.orange,
            title: ("alerts").tr,
            onTap: () {
              Navigator.pushNamed(context, "/alertList");
            },
          ),
          Divider(height: 1, indent: 72, endIndent: 16),
          _buildSettingItem(
            icon: Icons.lock_reset_rounded,
            iconColor: Colors.blue,
            title: ("changePassword").tr,
            onTap: () {
              changePasswordDialog(context);
            },
          ),
          Divider(height: 1, indent: 72, endIndent: 16),
          _buildInfoItem(
            icon: Icons.calendar_today_rounded,
            iconColor: Colors.green,
            title: ("userExpirationTime").tr,
            value: user!.expiration_date != null
                ? user!.expiration_date!
                : ("noData").tr,
          ),
          Divider(height: 1, indent: 72, endIndent: 16),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.language_rounded,
                    color: Colors.purple,
                    size: 24,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Text(
                    ("loginLanguage").tr,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: CustomColor.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButton<String>(
                    value: dropdownValue,
                    elevation: 16,
                    isDense: true,
                    underline: SizedBox(),
                    style: TextStyle(
                      color: CustomColor.primaryColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    onChanged: (String? newValue) {
                      setState(() {
                        dropdownValue = newValue;
                        if (newValue == "Español") {
                          prefs!.setString("language", "es");
                          var locale = Locale('es', 'ES');
                          Get.updateLocale(locale);
                        } else if (newValue == "Portugués") {
                          prefs!.setString("language", "pt");
                          var locale = Locale('pt', 'BR');
                          Get.updateLocale(locale);
                        } else if (newValue == "English") {
                          prefs!.setString("language", "en");
                          var locale = Locale('en', 'US');
                          Get.updateLocale(locale);
                        } else if (newValue == "Chinese") {
                          prefs!.setString("language", "cn");
                          var locale = Locale('zh', 'CN');
                          Get.updateLocale(locale);
                        }
                      });
                      Phoenix.rebirth(context);
                    },
                    items: <String>['Español', 'Portugués', 'Chinese', 'English']
                        .map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 24,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 18,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 24,
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void changePasswordDialog(BuildContext context) {
    Dialog simpleDialog = Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
          return Container(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: CustomColor.primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.lock_reset_rounded,
                        color: CustomColor.primaryColor,
                        size: 24,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        ('changePassword').tr,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 24),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _newPassword,
                    decoration: InputDecoration(
                      labelText: ('newPassword').tr,
                      prefixIcon: Icon(Icons.lock_outline_rounded,
                          color: CustomColor.primaryColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                    obscureText: true,
                  ),
                ),
                SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _retypePassword,
                    decoration: InputDecoration(
                      labelText: ('retypePassword').tr,
                      prefixIcon: Icon(Icons.lock_outline_rounded,
                          color: CustomColor.primaryColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                    obscureText: true,
                  ),
                ),
                SizedBox(height: 24),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Container(
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[300],
                            foregroundColor: Colors.black87,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          child: Text(
                            ('cancel').tr,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: CustomColor.primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            if (_newPassword.text == _retypePassword.text) {
                              APIService.changePassword(_newPassword.text)
                                  .then((value) => {
                                        prefs!.clear(),
                                        Navigator.pushNamedAndRemoveUntil(
                                            context,
                                            "/login",
                                            (Route<dynamic> route) => false)
                                      });
                            } else {
                              AlertDialogCustom().showAlertDialog(
                                  context,
                                  ('passwordsDoNotMatch').tr,
                                  ('changePassword').tr,
                                  ('ok').tr);
                            }
                          },
                          child: Text(
                            ('ok').tr,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }));
    showDialog(
        context: context, builder: (BuildContext context) => simpleDialog);
  }

  Future<void> showAlertDialog() async{
    Widget cancelButton = ElevatedButton(
      child: Text(('cancel').tr),
      onPressed: () {
        Navigator.pop(context);
      },
    );

    Widget onButton = ElevatedButton(
      child: Text(('ok').tr),
      onPressed: () {
        APIService.changePassword("12345").then((value) => {
              AlertDialogCustom().showAlertDialog(
                  context,
                  ('passwordUpdatedSuccessfully').tr,
                  ('changePassword').tr,
                  ('ok').tr)
            });
      },
    );
    // set up the AlertDialog
    AlertDialog alert = AlertDialog(
      title: Text(('changePassword').tr),
      content:
          Text("El enlace de restablecimiento de contraseña envió su correo"),
      actions: [
        cancelButton,
        onButton,
      ],
    );

    // show the dialog
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return alert;
      },
    );
  }
}

class AboutPageArguments {
  final String title;
  final String url;
  AboutPageArguments(this.title, this.url);
}
