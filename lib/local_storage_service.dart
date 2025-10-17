import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  Future<void> clearStorage() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      print('[clearStorage] Success clear');
    } catch (e) {
      print('[clearStorage] Error Occurred $e');
    }
  }

  Future<void> setString(String key, String value) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
      print('[setString] value $key =  $value');
    } catch (e) {
      print('[setString] Error Occurred $e');
    }
  }

  Future<void> setInt(String key, int value) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setInt(key, value);
      print('[setInt] value $key =  $value');
    } catch (e) {
      print('[setInt] Error Occurred $e');
    }
  }

  Future<void> setDouble(String key, double value) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(key, value);
      print('[setDouble] value $key =  $value');
    } catch (e) {
      print('[setDouble] Error Occurred $e');
    }
  }

  Future<void> setBool(String key, bool value) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
      print('[setBool] value $key =  $value');
    } catch (e) {
      print('[setBool] Error Occurred $e');
    }
  }

  Future<String?> getString(String key) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(key);
      print('[getString] $key =  $data');
      return data;
    } catch (e) {
      print('[getString] Error Occurred $e');
    }
  }

  Future<int?> getInt(String key) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final data = prefs.getInt(key);
      print('[getInt] $key =  $data');
      return data;
    } catch (e) {
      print('[getInt] Error Occurred $e');
      return null;
    }
  }

  Future<double?> getDouble(String key) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final data = prefs.getDouble(key);
      print('[getDouble] $key =  $data');
      return data;
    } catch (e) {
      print('[getDouble] Error Occurred $e');
      return null;
    }
  }

  Future<bool?> getBool(String key) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final data = prefs.getBool(key);

      return data;
    } catch (e) {
      print('[getDouble] Error Occurred $e');
      return null;
    }
  }

  Future<void> removeValue(String key) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
      print('[removeValue] Success Remove');
    } catch (e) {
      print('[removeValue] Error Occurred $e');
    }
  }
}
