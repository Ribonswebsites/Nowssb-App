/// Live weather for the Profile > Weather page (Instagram DIQzR8wgarb).
/// Open-Meteo, no API key. The chosen city is kept on the phone.
library;

import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum WeatherMood { clear, cloudy, rain, storm, snow, wind, night }

class WeatherPlace {
  const WeatherPlace(this.name, this.country, this.lat, this.lon);
  final String name;
  final String country;
  final double lat;
  final double lon;
}

class WeatherNow {
  const WeatherNow({
    required this.city,
    required this.country,
    required this.tempC,
    required this.code,
    required this.windKmh,
    required this.uv,
    required this.isDay,
    required this.hourlyTemps,
    required this.hourlyHours,
    this.hourlyCodes = const [],
    this.hourlyWinds = const [],
    this.hourlyUv = const [],
    this.hourlyIsDay = const [],
    this.offline = false,
  });

  final String city;
  final String country;
  final double tempC;
  final int code;
  final double windKmh;
  final double uv;
  final bool isDay;
  final List<double> hourlyTemps;
  final List<int> hourlyHours;
  final List<int> hourlyCodes;
  final List<double> hourlyWinds;
  final List<double> hourlyUv;
  final List<bool> hourlyIsDay;
  final bool offline;

  WeatherMood get mood {
    if (!isDay && code <= 2) return WeatherMood.night;
    if (code >= 95) return WeatherMood.storm;
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) return WeatherMood.snow;
    if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return WeatherMood.rain;
    if (windKmh >= 28) return WeatherMood.wind;
    if (code >= 2) return WeatherMood.cloudy;
    return WeatherMood.clear;
  }

  String get condition {
    switch (mood) {
      case WeatherMood.clear:
        return 'Clear sky';
      case WeatherMood.cloudy:
        return code == 45 || code == 48 ? 'Foggy' : 'Cloudy';
      case WeatherMood.rain:
        return 'Rain';
      case WeatherMood.storm:
        return 'Storm';
      case WeatherMood.snow:
        return 'Snow';
      case WeatherMood.wind:
        return 'Windy';
      case WeatherMood.night:
        return 'Clear night';
    }
  }

  WeatherNow copyWith({WeatherMood? forceMood, String? city}) {
    // force is applied by callers through a wrapper; kept simple.
    return this;
  }
}

class WeatherService {
  WeatherService._();
  static final instance = WeatherService._();

  static const _kCity = 'nwsb_weather_city';
  static const _kCountry = 'nwsb_weather_country';
  static const _kLat = 'nwsb_weather_lat';
  static const _kLon = 'nwsb_weather_lon';
  static const _kAuto = 'nwsb_weather_auto_routine';

  /// Tests and offline previews inject a snapshot.
  static WeatherNow? debugNow;
  static Future<List<WeatherPlace>> Function(String query)? debugSearch;

  static const fallback = WeatherNow(
    city: 'Nagpur',
    country: 'India',
    tempC: 14,
    code: 95,
    windKmh: 22,
    uv: 2,
    isDay: true,
    hourlyTemps: [12, 13, 14, 14, 13, 12],
    hourlyHours: [15, 18, 21, 0, 3, 6],
    offline: true,
  );

  Future<WeatherPlace> savedPlace() async {
    try {
      final p = await SharedPreferences.getInstance();
      final name = p.getString(_kCity);
      if (name != null && name.isNotEmpty) {
        return WeatherPlace(
          name,
          p.getString(_kCountry) ?? '',
          p.getDouble(_kLat) ?? 21.1458,
          p.getDouble(_kLon) ?? 79.0882,
        );
      }
    } catch (_) {}
    return const WeatherPlace('Nagpur', 'India', 21.1458, 79.0882);
  }

  Future<void> savePlace(WeatherPlace place) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kCity, place.name);
    await p.setString(_kCountry, place.country);
    await p.setDouble(_kLat, place.lat);
    await p.setDouble(_kLon, place.lon);
  }

  Future<bool> autoSync() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool(_kAuto) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> setAutoSync(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kAuto, v);
  }

  Future<WeatherNow> load() async {
    if (debugNow != null) return debugNow!;
    final place = await savedPlace();
    final inTest = WidgetsBindingSafe.isTest;
    if (inTest) {
      return WeatherNow(
        city: place.name,
        country: place.country,
        tempC: fallback.tempC,
        code: fallback.code,
        windKmh: fallback.windKmh,
        uv: fallback.uv,
        isDay: fallback.isDay,
        hourlyTemps: fallback.hourlyTemps,
        hourlyHours: fallback.hourlyHours,
        offline: true,
      );
    }
    try {
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
        '?latitude=${place.lat}&longitude=${place.lon}'
        '&current=temperature_2m,weather_code,wind_speed_10m,is_day,uv_index'
        '&hourly=temperature_2m,weather_code,wind_speed_10m,uv_index,is_day&forecast_days=2&timezone=auto',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) throw Exception('weather ${res.statusCode}');
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      final cur = j['current'] as Map<String, dynamic>;
      final hourly = j['hourly'] as Map<String, dynamic>?;
      final temps = <double>[];
      final hours = <int>[];
      final codes = <int>[];
      final winds = <double>[];
      final uvs = <double>[];
      final days = <bool>[];
      if (hourly != null) {
        final t = (hourly['temperature_2m'] as List?) ?? const [];
        final times = (hourly['time'] as List?) ?? const [];
        final hc = (hourly['weather_code'] as List?) ?? const [];
        final hw = (hourly['wind_speed_10m'] as List?) ?? const [];
        final hu = (hourly['uv_index'] as List?) ?? const [];
        final hd = (hourly['is_day'] as List?) ?? const [];
        final nowIso = '${cur['time'] ?? ''}';
        var start = 0;
        for (var i = 0; i < times.length; i++) {
          final ts = '${times[i]}';
          if (ts == nowIso || (nowIso.length >= 13 && ts.length >= 13 && ts.substring(0, 13) == nowIso.substring(0, 13))) {
            start = i;
            break;
          }
        }
        for (var k = 0; k < 24; k++) {
          final i = start + k;
          if (i >= t.length) break;
          temps.add((t[i] as num).toDouble());
          final ts = '${times[i]}';
          final hh = ts.length >= 13 ? int.tryParse(ts.substring(11, 13)) ?? 0 : 0;
          hours.add(hh);
          codes.add(i < hc.length ? (hc[i] as num).toInt() : ((cur['weather_code'] as num?)?.toInt() ?? 0));
          winds.add(i < hw.length ? (hw[i] as num).toDouble() : ((cur['wind_speed_10m'] as num?)?.toDouble() ?? 0));
          uvs.add(i < hu.length ? (hu[i] as num).toDouble() : ((cur['uv_index'] as num?)?.toDouble() ?? 0));
          days.add(i < hd.length ? (hd[i] as num).toInt() != 0 : ((cur['is_day'] as num?)?.toInt() != 0));
        }
      }
      return WeatherNow(
        city: place.name,
        country: place.country,
        tempC: (cur['temperature_2m'] as num?)?.toDouble() ?? 14,
        code: (cur['weather_code'] as num?)?.toInt() ?? 3,
        windKmh: (cur['wind_speed_10m'] as num?)?.toDouble() ?? 0,
        uv: (cur['uv_index'] as num?)?.toDouble() ?? 0,
        isDay: (cur['is_day'] as num?)?.toInt() != 0,
        hourlyTemps: temps,
        hourlyHours: hours,
        hourlyCodes: codes,
        hourlyWinds: winds,
        hourlyUv: uvs,
        hourlyIsDay: days,
      );
    } catch (e) {
      debugPrint('NowssB weather: $e');
      return WeatherNow(
        city: place.name,
        country: place.country,
        tempC: fallback.tempC,
        code: fallback.code,
        windKmh: fallback.windKmh,
        uv: fallback.uv,
        isDay: true,
        hourlyTemps: fallback.hourlyTemps,
        hourlyHours: fallback.hourlyHours,
        offline: true,
      );
    }
  }

  Future<List<WeatherPlace>> search(String query) async {
    final q = query.trim();
    if (q.length < 2) return const [];
    if (debugSearch != null) return debugSearch!(q);
    if (WidgetsBindingSafe.isTest) return const [];
    try {
      final uri = Uri.parse(
        'https://geocoding-api.open-meteo.com/v1/search?name=${Uri.encodeQueryComponent(q)}&count=8&language=en&format=json',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return const [];
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      final list = (j['results'] as List?) ?? const [];
      return [
        for (final e in list)
          if (e is Map)
            WeatherPlace(
              '${e['name'] ?? ''}',
              '${e['country'] ?? ''}',
              (e['latitude'] as num).toDouble(),
              (e['longitude'] as num).toDouble(),
            ),
      ];
    } catch (_) {
      return const [];
    }
  }
}

class WidgetsBindingSafe {
  static bool get isTest {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');
    } catch (_) {
      return false;
    }
  }
}

