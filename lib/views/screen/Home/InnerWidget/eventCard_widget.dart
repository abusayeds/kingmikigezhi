import 'package:event_sharing/helpers/app_date_format.dart';
import 'package:event_sharing/helpers/event_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../models/event_model.dart';

/// Calendar event card (client comment 12-30 #5-#7):
/// white background with a border in the person's colour, no image, and
/// always the same layout:
///
///   Title
///   Location                         Start – End
///   Note (one line)
///
/// An empty value is shown as '-'.
class EventCardWidget extends StatelessWidget {
  final String? title;
  final String? location;
  final DateTime? start;
  final DateTime? end;
  final String? note;

  /// Border colour: the colour of the person the event belongs to.
  final Color borderColor;

  /// Feed event (shows the "more" menu); null for a home event.
  final EventModel? eventModel;

  final double? width;

  const EventCardWidget({
    super.key,
    this.title,
    this.location,
    this.start,
    this.end,
    this.note,
    required this.borderColor,
    this.eventModel,
    this.width,
  });

  /// Card for a feed event: registration opens → deadline.
  factory EventCardWidget.fromEvent(EventModel e,
      {required Color borderColor, double? width}) {
    return EventCardWidget(
      title: e.eventName,
      location: e.location,
      start: e.schedule?.registrationDate,
      end: e.schedule?.deadline,
      note: e.note,
      borderColor: borderColor,
      eventModel: e,
      width: width,
    );
  }

  static String _orDash(String? v) {
    final t = (v ?? '').trim();
    return t.isEmpty ? '-' : t;
  }

  static bool _sameDay(DateTime a, DateTime b) {
    final x = a.toLocal(), y = b.toLocal();
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }

  /// "10:00 – 12:00" on one day, otherwise "Jan. 01 2027 – Jan. 05 2027".
  String _range() {
    if (start == null && end == null) return '-';
    if (start != null && end != null && _sameDay(start!, end!)) {
      return '${AppDateFormat.time(start)} – ${AppDateFormat.time(end)}';
    }
    return '${AppDateFormat.date(start)} – ${AppDateFormat.date(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final text = TextStyle(fontSize: 12.sp, color: Colors.black87);
    return Container(
      width: width ?? MediaQuery.of(context).size.width * 0.9,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 14.h),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(right: eventModel != null ? 28.w : 0),
                  child: Text(
                    _orDash(title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16.sp),
                  ),
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _orDash(location),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Text(_range(), maxLines: 1, style: text),
                  ],
                ),
                SizedBox(height: 10.h),
                Text(
                  _orDash(note),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.copyWith(color: Colors.black54),
                ),
              ],
            ),
          ),
          if (eventModel != null)
            Positioned(
              top: 4.h,
              right: 6.w,
              child: EventMoreMenuButton(
                event: eventModel,
                iconColor: Colors.black54,
                iconSize: 22,
              ),
            ),
        ],
      ),
    );
  }
}
