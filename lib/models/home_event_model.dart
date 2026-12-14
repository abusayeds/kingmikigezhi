class HomeEventModel {
  final String? id;
  final String? title;
  final String? location;
  final String? member;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? repeatFunction;
  final String? url;
  final String? note;
  final String? createdById;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  HomeEventModel({
    this.id,
    this.title,
    this.location,
    this.member,
    this.startsAt,
    this.endsAt,
    this.repeatFunction,
    this.url,
    this.note,
    this.createdById,
    this.createdAt,
    this.updatedAt,
  });

  static final RegExp _uuid = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
      caseSensitive: false);

  /// Whose event this is: the family member chosen in the Create form
  /// ([member] holds their userId), otherwise the person who created it.
  /// Older events stored words like "Family" in [member]; those count as
  /// the creator's own.
  String get ownerUserId {
    final m = (member ?? '').trim();
    if (_uuid.hasMatch(m)) return m;
    return (createdById ?? '').trim();
  }

  factory HomeEventModel.fromJson(Map<String, dynamic> json) => HomeEventModel(
    id: json["id"],
    title: json["title"],
    location: json["location"],
    member: json["member"],
    startsAt: _parseDateTime(json["startsAt"]),
    endsAt: _parseDateTime(json["endsAt"]),
    repeatFunction: json["repeatFunction"],
    url: json["url"],
    note: json["note"],
    createdById: json["createdById"],
    createdAt: _parseDateTime(json["createdAt"]),
    updatedAt: _parseDateTime(json["updatedAt"]),
  );

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    // The API sends UTC ("...Z"); show and group by the phone's local time,
    // otherwise 3:55 PM shows as 09:55 AM and late events land on the
    // previous day in the calendar.
    if (value is DateTime) return value.toLocal();
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value)?.toLocal();
    }
    return null;
  }
}
