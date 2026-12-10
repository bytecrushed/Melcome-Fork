
import 'package:melcombe/main.dart';
import 'package:melcombe/src/service/cache/sdk_shared_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

final 

class SDKSharedPreferencesImpl extends SDKSharedPreferences<SharedPreferences> {
  static final SDKSharedPreferencesImpl _instance =
      SDKSharedPreferencesImpl._();
  factory SDKSharedPreferencesImpl() => _instance;
  SDKSharedPreferencesImpl._();

  static SharedPreferences? _sharedPreferences;

  @override
  Future<bool> setString(String key, String value) {
    return _sharedPreferences?.setString(key, value) ??
        SharedPreferences.getInstance().then((store) => store.setString(key, value));
  }

  @override
  String? getString(String key) {
    return _sharedPreferences?.getString(key);
  }

  @override
  Future<bool> setDouble(String key, double value) {
    return _sharedPreferences?.setDouble(key, value) ??
        SharedPreferences.getInstance().then((store) => store.setDouble(key, value));
  }

  @override
  double? getDouble(String key) {
    return _sharedPreferences?.getDouble(key);
  }

  @override
  Future<bool> setBool(String key, bool value) {
    return _sharedPreferences?.setBool(key, value) ??
        SharedPreferences.getInstance().then((store) => store.setBool(key, value));
  }

  @override
  bool? getBool(String key) {
    return _sharedPreferences?.getBool(key);
  }

  @override
  Future<bool> setInt(String key, int value) {
   return _sharedPreferences?.setInt(key, value) ??
        SharedPreferences.getInstance().then((store) => store.setInt(key, value));
  }

  @override
  int? getInt(String key) {
    return _sharedPreferences?.getInt(key);
  }

  @override
  Future<bool> setStringList(String key, List<String> value) {
    return _sharedPreferences?.setStringList(key, value) ??
        SharedPreferences.getInstance().then((store) => store.setStringList(key, value));
  }

  @override
  List<String>? getStringList(String key) {
    return _sharedPreferences?.getStringList(key);
  }

  @override
  Future<bool> remove(String key) {
    return SharedPreferences.getInstance().then((store) => store.remove(key));
  }

  @override
  Future<bool> clear() {
    return SharedPreferences.getInstance().then((store) => store.clear());
  }

  @override
  Future<bool> containsKey(String key) {
    return SharedPreferences.getInstance()
        .then((store) => store.containsKey(key));
  }

  @override
  Future<void> reload() {
    return SharedPreferences.getInstance().then((store) => store.reload());
  }

  @override
  Future<SharedPreferences> get getSharedPreferences {
    return SharedPreferences.getInstance();
  }

  @override
  Future init() async {
    try {
      _sharedPreferences = await SharedPreferences.getInstance();
      talker.log('Shared Preferences Initialized');
    } catch (e) {
      _sharedPreferences = null;
      talker.error('Shared Preferences Initialization Failed');
    }
  }
}
