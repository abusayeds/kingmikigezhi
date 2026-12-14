import 'package:event_sharing/helpers/family_member_options.dart';
import 'package:event_sharing/models/event_model.dart';

/// "History: 2023 · 1st winner" for an event card, or null.
///
/// The previous events and ranks on an event are the ones its creator
/// attended, so they are shown only on the viewer's own events. With no
/// such record the card shows no History line at all.
String? personalHistoryLabel(EventModel? event) {
  if (event == null) return null;
  final me = currentUserId();
  final creator = (event.creatorId ?? event.creator?.id ?? '').trim();
  if (me.isEmpty || creator != me) return null;

  final records = (event.previousEvents ?? [])
      .where((r) => (r.recordName ?? '').trim().isNotEmpty)
      .toList();
  if (records.isEmpty) return null;

  // Most recent achievement first.
  records.sort((a, b) {
    final ad = a.date, bd = b.date;
    if (ad == null && bd == null) return 0;
    if (ad == null) return 1;
    if (bd == null) return -1;
    return bd.compareTo(ad);
  });
  final latest = records.first;
  final rank = latest.recordName!.trim();
  final year = latest.date?.year;
  return year == null ? 'History: $rank' : 'History: $year · $rank';
}
