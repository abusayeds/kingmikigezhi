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
///   • Location                       • Start – End
///   • Note (one line)                             ⋯
///
/// Each field has a dot in the person's colour (12-31). The "more" button
/// sits at the bottom right. An empty value is shown as '-'.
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

  /// "More" button for a home (calendar) event.
  final Widget? menu;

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
    this.menu,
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

  Widget _dot() => Container(
        width: 7.w,
        height: 7.w,
        margin: EdgeInsets.only(right: 6.w),
        decoration: BoxDecoration(color: borderColor, shape: BoxShape.circle),
      );

  @override
  Widget build(BuildContext context) {
    final text = TextStyle(fontSize: 12.sp, color: Colors.black87);
    final more = eventModel != null
        ? EventMoreMenuButton(
            event: eventModel,
            iconColor: Colors.black54,
            iconSize: 22,
          )
        : menu;
    return Container(
      width: width ?? MediaQuery.of(context).size.width * 0.9,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 10.w, 6.h),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(right: 6.w),
              child: Text(
                _orDash(title),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16.sp),
              ),
            ),
            SizedBox(height: 10.h),
            Padding(
              padding: EdgeInsets.only(right: 6.w),
              child: Row(
                children: [
                  _dot(),
                  // Location keeps ~40% of the row; a long date range shrinks
                  // a little instead of squeezing the location to "…".
                  Expanded(
                    flex: 4,
                    child: Text(
                      _orDash(location),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  _dot(),
                  Expanded(
                    flex: 6,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(_range(), maxLines: 1, style: text),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 4.h),
            Row(
              children: [
                _dot(),
                Expanded(
                  child: Text(
                    _orDash(note),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.copyWith(color: Colors.black54),
                  ),
                ),
                SizedBox(
                  height: 36.h,
                  width: 36.w,
                  child: more == null ? null : Center(child: more),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
