// The parts of the backend's responses the app renders, written from the Phase 18 schemas and real
// responses. Fields the app does not show are not modelled.

typedef Json = Map<String, dynamic>;

Json _map(Object? value) => value as Json;
List<T> _list<T>(Object? value, T Function(Json) parse) => [
  for (final item in value as List? ?? const []) parse(item as Json),
];
List<String> _strings(Object? value) =>
    (value as List? ?? const []).cast<String>();
double _double(Object? value) => (value as num).toDouble();

class User {
  User.fromJson(Json j)
    : displayName = j['display_name'] as String?,
      memoryConsent = j['memory_consent'] as bool,
      notificationConsent = j['notification_consent'] as bool,
      analyticsConsent = j['analytics_consent'] as bool;

  final String? displayName;
  final bool memoryConsent;
  final bool notificationConsent;
  final bool analyticsConsent;
}

class BirthProfile {
  BirthProfile.fromJson(Json j)
    : id = j['id'] as String,
      label = j['label'] as String,
      birthDate = j['birth_date'] as String,
      birthTime = j['birth_time'] as String?,
      timePrecision = j['time_precision'] as String,
      uncertaintySeconds = j['time_uncertainty_seconds'] as int?,
      timezone = j['timezone'] as String,
      latitude = _double(j['latitude']),
      longitude = _double(j['longitude']),
      placeLabel = j['place_label'] as String?,
      disambiguation = j['disambiguation'] as String,
      version = j['version'] as int;

  final String id;
  final String label;
  final String birthDate;
  final String? birthTime;
  final String timePrecision;
  final int? uncertaintySeconds;
  final String timezone;
  final double latitude;
  final double longitude;
  final String? placeLabel;
  final String disambiguation;
  final int version;

  String? get shortTime => birthTime?.substring(0, 5);
  String get place => placeLabel ?? '$latitude, $longitude';
}

class ChartHouse {
  ChartHouse.fromJson(Json j)
    : house = j['house'] as int,
      rashi = j['rashi'] as String,
      lord = j['lord'] as String;

  final int house;
  final String rashi;
  final String lord;
}

class Chart {
  Chart.fromJson(Json j)
    : label = j['label'] as String,
      varga = j['varga'] as int,
      houses = _list(j['houses'], ChartHouse.fromJson),
      planets = _list(
        j['planets'],
        (p) => (body: p['body'] as String, house: p['house'] as int),
      );

  final String label;
  final int varga;
  final List<ChartHouse> houses;
  final List<({String body, int house})> planets;
}

class KundliPlanet {
  KundliPlanet.fromJson(Json j)
    : body = j['body'] as String,
      rashi = j['rashi'] as String,
      degree = _double(j['degree_in_sign']),
      house = j['house'] as int,
      dignity = j['dignity'] as String?,
      retrograde = j['retrograde'] as bool,
      combust = j['combust'] as bool?,
      nakshatra = _map(j['nakshatra'])['nakshatra'] as String,
      pada = _map(j['nakshatra'])['pada'] as int,
      nearBoundary = _map(j['nakshatra'])['near_boundary'] as bool;

  final String body;
  final String rashi;
  final double degree;
  final int house;
  final String? dignity;
  final bool retrograde;
  final bool? combust;
  final String nakshatra;
  final int pada;
  final bool nearBoundary;
}

class Kundli {
  Kundli._(Json response, Json k, Json astronomical, Json config)
    : timePrecision = response['time_precision'] as String,
      charts = [
        for (final c in _map(k['charts']).values) Chart.fromJson(c as Json),
      ]..sort((a, b) => a.varga - b.varga),
      chandra = Chart.fromJson(_map(k['chandra_chart'])),
      planets = _list(k['planets'], KundliPlanet.fromJson),
      houses = _list(k['houses'], ChartHouse.fromJson),
      lagnaRashi = _map(k['lagna'])['rashi'] as String,
      lagnaDegree = _double(_map(k['lagna'])['degree_in_sign']),
      engineVersion = _map(k['metadata'])['engine_version'] as String,
      standardsVersion = _map(k['metadata'])['standards_version'] as String,
      houseSystem = _map(k['metadata'])['house_system'] as String,
      ephemeris = astronomical['ephemeris_mode'] as String,
      ayanamsa = config['ayanamsa'] as String,
      nodes = config['node_convention'] as String;

  factory Kundli.fromJson(Json j) {
    final kundli = _map(j['kundli']);
    final metadata = _map(_map(kundli['astronomical'])['metadata']);
    return Kundli._(j, kundli, metadata, _map(metadata['calculation_config']));
  }

  final String timePrecision;
  final List<Chart> charts;
  final Chart chandra;
  final List<KundliPlanet> planets;
  final List<ChartHouse> houses;
  final String lagnaRashi;
  final double lagnaDegree;
  final String engineVersion;
  final String standardsVersion;
  final String houseSystem;
  final String ephemeris;
  final String ayanamsa;
  final String nodes;
}

class DashaPeriod {
  DashaPeriod.fromJson(Json j)
    : id = j['period_id'] as String,
      parentId = j['parent_id'] as String?,
      level = j['level'] as String,
      lord = j['lord'] as String,
      start = j['start_utc'] as String,
      end = j['end_utc'] as String,
      truncatedAtBirth = j['truncated_at_birth'] as bool? ?? false;

  final String id;
  final String? parentId;
  final String level;
  final String lord;
  final String start;
  final String end;
  final bool truncatedAtBirth;
}

class Dasha {
  Dasha.fromJson(Json j)
    : evaluable = j['status'] != 'not_evaluable',
      current = {
        for (final e in (j['current'] as Json? ?? const {}).entries)
          if (e.value != null) e.key: DashaPeriod.fromJson(e.value as Json),
      },
      periods = _list((j['facts'] as Json?)?['periods'], DashaPeriod.fromJson);

  final bool evaluable;
  final Map<String, DashaPeriod> current;
  final List<DashaPeriod> periods;
}

class TransitState {
  TransitState.fromJson(Json j)
    : body = j['body'] as String,
      sign = j['sign'] as String,
      degree = _double(j['degree_in_sign']),
      nakshatra = j['nakshatra'] as String,
      pada = j['pada'] as int,
      retrograde = j['retrograde'] as bool,
      houseFromMoon = j['house_from_moon'] as int?;

  final String body;
  final String sign;
  final double degree;
  final String nakshatra;
  final int pada;
  final bool retrograde;
  final int? houseFromMoon;
}

class Transit {
  Transit._(Json? s)
    : at = s?['at_utc'] as String?,
      states = _list(s?['states'], TransitState.fromJson),
      contacts = _list(
        s?['contacts'],
        (c) => (
          transit: c['transit_body'] as String,
          natal: c['natal_body'] as String,
          kind: c['kind'] as String,
          sign: c['transit_sign'] as String,
        ),
      ),
      sadeSatiInBand = (s?['sade_sati'] as Json?)?['in_band'] as bool?,
      sadeSatiPhase = (s?['sade_sati'] as Json?)?['phase'] as String?;

  factory Transit.fromJson(Json j) =>
      Transit._(_map(j['facts'])['snapshot'] as Json?);

  final String? at;
  final List<TransitState> states;
  final List<({String transit, String natal, String kind, String sign})>
  contacts;
  final bool? sadeSatiInBand;
  final String? sadeSatiPhase;
}

class PanchangElement {
  PanchangElement.fromJson(Json j)
    : name = j['name'] as String,
      start = _map(j['start'])['local'] as String,
      end = _map(j['end'])['local'] as String,
      atSunrise = j['current_at_sunrise'] as bool;

  final String name;
  final String start;
  final String end;
  final bool atSunrise;
}

String? _instant(Object? event) =>
    ((event as Json?)?['instant'] as Json?)?['local'] as String?;

class Panchang {
  Panchang._(Json j)
    : date = j['date'] as String,
      status = j['status'] as String,
      reason = j['reason'] as String?,
      sunrise = _instant(j['sunrise']),
      sunset = _instant(j['sunset']),
      moonrise = _instant(j['moonrise']),
      moonset = _instant(j['moonset']),
      weekday = (j['vara'] as Json?)?['weekday'] as String?,
      paksha = (j['tithi_at_sunrise'] as Json?)?['paksha'] as String?,
      amantaMonth = (j['lunar_month'] as Json?)?['amanta_month'] as String?,
      purnimantaMonth =
          (j['lunar_month'] as Json?)?['purnimanta_month'] as String?,
      tithis = _list(j['tithis'], PanchangElement.fromJson),
      nakshatras = _list(j['nakshatras'], PanchangElement.fromJson),
      yogas = _list(j['yogas'], PanchangElement.fromJson),
      karanas = _list(j['karanas'], PanchangElement.fromJson),
      dayParts = _list(
        j['day_parts'],
        (p) => (
          kind: p['kind'] as String,
          period: p['period'] as String,
          start: _map(p['start'])['local'] as String,
          end: _map(p['end'])['local'] as String,
        ),
      ),
      notIncluded = _list(
        j['not_implemented'],
        (n) => '${n['item']}: ${n['reason']}',
      ),
      warnings = _strings(j['warnings']);

  factory Panchang.fromJson(Json j) => Panchang._(_map(j['panchang']));

  final String date;
  final String status;
  final String? reason;
  final String? sunrise;
  final String? sunset;
  final String? moonrise;
  final String? moonset;
  final String? weekday;
  final String? paksha;
  final String? amantaMonth;
  final String? purnimantaMonth;
  final List<PanchangElement> tithis;
  final List<PanchangElement> nakshatras;
  final List<PanchangElement> yogas;
  final List<PanchangElement> karanas;
  final List<({String kind, String period, String start, String end})> dayParts;
  final List<String> notIncluded;
  final List<String> warnings;

  static String? atSunrise(List<PanchangElement> elements) =>
      elements.where((e) => e.atSunrise).map((e) => e.name).firstOrNull;
}

class MuhurtaWindow {
  MuhurtaWindow.fromJson(Json j)
    : start = _map(j['start'])['local'] as String,
      end = _map(j['end'])['local'] as String,
      tithi = '${_map(j['facts_at_midpoint'])['tithi']}',
      nakshatra = _map(j['facts_at_midpoint'])['nakshatra'] as String,
      lagna = _map(j['facts_at_midpoint'])['lagna_sign'] as String,
      favourable = _map(j['summary'])['favourable'] as int,
      middling = _map(j['summary'])['middling'] as int,
      notEvaluated = _map(j['summary'])['not_evaluable'] as int;

  final String start;
  final String end;
  final String tithi;
  final String nakshatra;
  final String lagna;
  final int favourable;
  final int middling;
  final int notEvaluated;
}

class Claim {
  Claim.fromJson(Json j)
    : text = j['text'] as String,
      verifiedBy = j['verified_by'] as String?,
      evidence = _list(j['references'], (r) => r['evidence_id'] as String);

  final String text;
  final String? verifiedBy;
  final List<String> evidence;
}

class ChatAnswer {
  ChatAnswer.fromJson(Json j)
    : status = j['status'] as String,
      userMessage = j['language_user_message'] as String?,
      claims = _list(j['claims'], Claim.fromJson),
      disclaimers = _strings(j['disclaimers']),
      conversationId = j['conversation_id'] as String?;

  final String status;
  final String? userMessage;
  final List<Claim> claims;
  final List<String> disclaimers;
  final String? conversationId;
}

class ReportSection {
  ReportSection.fromJson(Json j)
    : domain = j['domain'] as String,
      status = j['status'] as String,
      support = j['support'] as String,
      reasons = _strings(j['reasons']),
      evidenceCount = j['evidence_count'] as int,
      narrationState = _map(j['narration'])['state'] as String,
      narrationReason = _map(j['narration'])['reason'] as String?,
      claims = _list(_map(j['narration'])['claims'], Claim.fromJson);

  final String domain;
  final String status;
  final String support;
  final List<String> reasons;
  final int evidenceCount;
  final String narrationState;
  final String? narrationReason;
  final List<Claim> claims;
}

class Report {
  Report.fromJson(Json j)
    : id = j['id'] as String,
      profileId = j['profile_id'] as String,
      status = j['status'] as String,
      domains = _strings(j['domains']),
      createdAt = j['created_at'] as String?,
      generatedAt = (j['content'] as Json?)?['generated_at'] as String?,
      sections = _list(
        (j['content'] as Json?)?['sections'],
        ReportSection.fromJson,
      ),
      raw = j;

  final String id;
  final String profileId;
  final String status;
  final List<String> domains;
  final String? createdAt;
  final String? generatedAt;
  final List<ReportSection> sections;

  /// The response as received, for the person's own copy of it.
  final Json raw;
}

typedef Factor = ({
  String name,
  String status,
  num? points,
  num? maxPoints,
  String? classification,
  String? reason,
  String note,
});

class Compatibility {
  Compatibility._(Json c, Json? totals)
    : reason = c['reason'] as String?,
      factors = _list(
        c['factors'],
        (f) => (
          name: f['name'] as String,
          status: f['status'] as String,
          points: f['points'] as num?,
          maxPoints: f['max_points'] as num?,
          classification: f['classification'] as String?,
          reason: f['reason'] as String?,
          note: f['note'] as String? ?? '',
        ),
      ),
      doshas = _list(
        c['doshas'],
        (d) => (name: d['name'] as String, state: d['state'] as String),
      ),
      hasTotal = totals != null,
      total = totals?['points'] as num?,
      maxTotal = totals?['max_points'] as num?,
      missing = _strings(totals?['missing_factors']);

  factory Compatibility.fromJson(Json j) {
    final result = _map(j['compatibility']);
    return Compatibility._(result, result['ashtakoot_total'] as Json?);
  }

  final String? reason;
  final List<Factor> factors;
  final List<({String name, String state})> doshas;
  final bool hasTotal;
  final num? total;
  final num? maxTotal;
  final List<String> missing;
}

String? _number(Object? item) {
  final map = item as Json?;
  if (map == null) return null;
  final reduction = map['reduction'] as Json?;
  if (reduction != null) return '${reduction['value']}';
  return (map['reason'] as String?)?.replaceAll('_', ' ');
}

class Numerology {
  Numerology._(Json n)
    : moolank = _number(n['moolank']),
      bhagyank = _number(n['bhagyank']),
      // Only a calculated number: without a name there is nothing to show.
      nameNumber = (n['name_number'] as Json?)?['reduction'] == null
          ? null
          : _number(n['name_number']);

  factory Numerology.fromJson(Json j) => Numerology._(_map(j['numerology']));

  final String? moolank;
  final String? bhagyank;
  final String? nameNumber;
}
