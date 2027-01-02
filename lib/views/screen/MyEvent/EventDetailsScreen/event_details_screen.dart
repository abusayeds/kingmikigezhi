import 'package:event_sharing/helpers/app_date_format.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:event_sharing/views/base/event_cover_image.dart';
import 'package:event_sharing/controllers/home_controller.dart';
import 'package:event_sharing/helpers/app_feedback.dart';
import 'package:event_sharing/helpers/event_actions.dart';
import 'package:event_sharing/helpers/route.dart';
import 'package:event_sharing/models/event_model.dart';
import 'package:event_sharing/services/api_service.dart';
import 'package:event_sharing/services/content_cache.dart';
import 'package:event_sharing/utils/api_constants.dart';
import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/app_icons.dart';
import 'package:event_sharing/utils/app_images.dart';
import 'package:event_sharing/utils/app_strings.dart';
import 'package:event_sharing/utils/style.dart';
import 'package:event_sharing/views/base/app_remote_image.dart';
import 'package:event_sharing/views/base/custom_button.dart';
import 'package:event_sharing/views/base/pull_to_refresh.dart';
import 'package:event_sharing/views/base/skeletons.dart';
import 'package:event_sharing/views/screen/MyEvent/controller/applied_event_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class EventDetailsScreen extends StatefulWidget {
  const EventDetailsScreen({super.key});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  EventModel? event;
  bool isLoading = true;
  bool _isApplying = false;
  bool _isVerifying = false;
  String? error;

  /// Edit history (point 8): who edited/verified this event, newest first.
  List<Map<String, dynamic>> _editLogs = [];
  bool _isLoadingEditLogs = false;
  /// Shown under "Created at" — uses last update date (updatedAt).
  String? _lastUpdatedDisplay;

  /// Group shown in the group dropdown; the first group by default. Only the
  /// selected group's rounds are listed and counted in the estimate.
  int _selectedGroupIndex = 0;

  List<Group> get _groups => event?.groups ?? const <Group>[];

  Group? get _selectedGroup {
    final groups = _groups;
    if (groups.isEmpty) return null;
    return groups[_selectedGroupIndex.clamp(0, groups.length - 1)];
  }

  static const Map<String, String> _conditionLabels = {
    'Equal': 'Equal',
    'UpTo': 'Up to',
    'DownTo': 'Down to',
    'Greater': 'Greater than',
    'GreaterAndEqual': 'Greater and equal',
    'Lower': 'Less than',
    'LowerAndEqual': 'Less and equal',
  };

  /// Criteria summary: "All", "Age: 6-12", "Class: Class A"; older groups
  /// without a preset label read "Age Up to 15".
  String _groupSummary(Group g) {
    final criteria = (g.criteria ?? '').trim();
    if (criteria.isEmpty || criteria == 'Default') {
      return g.valueLabel?.trim() == 'All' ? 'All' : '';
    }
    final label = g.valueLabel?.trim() ?? '';
    if (label.isNotEmpty) return '$criteria: $label';
    return [criteria, _conditionLabels[g.condition] ?? '', g.value ?? '']
        .where((part) => part.trim().isNotEmpty)
        .join(' ');
  }

  /// Dropdown text: the group's name, followed by its criteria in brackets
  /// when the name does not already say it ("Junior Group (Age Up to 15)").
  String _groupLabel(Group g) {
    final name = (g.name ?? '').trim();
    final summary = _groupSummary(g);
    if (name.isEmpty) return summary.isEmpty ? 'Group' : summary;
    if (summary.isEmpty ||
        name.toLowerCase().contains(summary.toLowerCase())) {
      return name;
    }
    return '$name ($summary)';
  }

  // ── Editable cost estimate ──
  bool _includeCost = true;
  bool _includeLateFee = true;
  /// Round keys currently included in the estimate (`groupId|roundId|index`).
  final Set<String> _includedRoundKeys = {};
  final TextEditingController _totalCostController = TextEditingController();
  bool _isEditingTotal = false;
  bool _manualTotalOverride = false;

  @override
  void initState() {
    super.initState();
    _fetchEventDetails();
    // Warm applied list so Apply / Applied state is accurate.
    _appliedController().fetchAppliedEvents(silent: true).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _totalCostController.dispose();
    super.dispose();
  }

  /// Share this event with people inside the app (connections) or outside it
  /// (any installed app), or just copy the link.
  Future<void> _shareEventLink() async {
    final current = event;
    if (current == null) return;

    final link = buildEventShareLink(current);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: AppColors.colorEDF2F4,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'Share event',
                  style: GoogleFonts.poppins(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.color414141,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  current.eventName ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12.sp, color: AppColors.greyColor),
                ),
                SizedBox(height: 16.h),
                _shareOption(
                  icon: Icons.group_outlined,
                  title: 'Share with your connections',
                  subtitle: 'Send an in-app invitation',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    openEventInvitationPage(current);
                  },
                ),
                _shareOption(
                  icon: Icons.ios_share,
                  title: 'Share outside the app',
                  subtitle: 'WhatsApp, Messages, Email and more',
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await shareEventViaChannel(
                      channel: 'system',
                      eventTitle: current.eventName ?? 'Event',
                      eventLink: link,
                    );
                  },
                ),
                _shareOption(
                  icon: Icons.link,
                  title: 'Copy link',
                  subtitle: link.isEmpty ? 'No link available' : link,
                  enabled: link.isNotEmpty,
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await Clipboard.setData(ClipboardData(text: link));
                    Fluttertoast.showToast(msg: 'Event link copied');
                  },
                ),
                SizedBox(height: 8.h),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _shareOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12.h),
          child: Row(
            children: [
              Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.colorEDF2F4,
                ),
                child: Icon(icon, size: 20.sp, color: AppColors.primaryColor),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                        color: AppColors.color414141,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11.sp, color: AppColors.greyColor),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right,
                  size: 20.sp, color: AppColors.greyColor),
            ],
          ),
        ),
      ),
    );
  }

  bool get _isOwner => isEventOwner(event);

  bool get _isVerified => event?.isVerified == true;

  /// Pull the edit history so the page can show who changed what, and build
  /// the contributor avatar row from real editors.
  Future<void> _loadEditHistory() async {
    final eventId = event?.id;
    if (eventId == null || eventId.isEmpty) return;

    if (mounted) setState(() => _isLoadingEditLogs = _editLogs.isEmpty);
    try {
      final api = Get.find<ApiService>();
      final response = await api.get(
        '${ApiConstants.eventEditLogs(eventId)}?page=1&limit=50',
      );
      if (response is Map && response['success'] == true) {
        final data = response['data'];
        final logs = data is List
            ? data
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : <Map<String, dynamic>>[];
        if (mounted) setState(() => _editLogs = logs);
      }
    } catch (_) {
      // History is supplementary — never block the page on it.
    } finally {
      if (mounted) setState(() => _isLoadingEditLogs = false);
    }
  }

  /// Unique contributors (editors + verifiers) taken from the edit history.
  List<Map<String, dynamic>> get _contributors {
    final seen = <String>{};
    final people = <Map<String, dynamic>>[];
    for (final log in _editLogs) {
      final editor = log['editor'];
      if (editor is! Map) continue;
      final id = editor['id']?.toString() ?? '';
      if (id.isEmpty || seen.contains(id)) continue;
      seen.add(id);
      people.add(Map<String, dynamic>.from(editor));
    }
    return people;
  }

  String _editorName(Map<String, dynamic>? editor) {
    if (editor == null) return 'Someone';
    final first = editor['firstName']?.toString().trim() ?? '';
    final last = editor['lastName']?.toString().trim() ?? '';
    final full = '$first $last'.trim();
    if (full.isNotEmpty) return full;
    final username = editor['username']?.toString().trim() ?? '';
    return username.isNotEmpty ? '@$username' : 'Someone';
  }

  /// Turn raw field names into something a reader understands.
  String _changedFieldsLabel(dynamic changedFields) {
    if (changedFields is! List || changedFields.isEmpty) {
      return 'Updated the event';
    }
    const labels = {
      'programId': 'Program',
      'organizer': 'Organizer',
      'location': 'Location',
      'eventPortal': 'Event portal',
      'registrationPortal': 'Registration portal',
      'description': 'Description',
      'note': 'Note',
      'coverImage': 'Cover photo',
      'schedule': 'Schedule',
      'groups': 'Groups',
      'previousEvents': 'History',
      'repeatConfig': 'Repeat settings',
      'isVerified': 'Verification',
      'isPublished': 'Published',
      'isActive': 'Active',
      'isSharedToCommunity': 'Community sharing',
      'isUserAgreementAccepted': 'User agreement',
    };
    final readable = changedFields
        .map((f) => labels[f.toString()] ?? f.toString())
        .toSet()
        .toList();
    return 'Updated ${readable.join(', ')}';
  }

  static const Color _actionIconColor = Color(0xFF4C7E95);
  static const Color _verifiedGreen = Color(0xFF2E7D32);

  /// Round icon button used for Edit, Verify and Share so all three share
  /// one size, background, padding and tap area.
  Widget _roundAction({
    required String tooltip,
    required VoidCallback? onTap,
    required Widget icon,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.colorEDF2F4,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 38.w,
            height: 38.w,
            child: Padding(
              padding: EdgeInsets.all(8.w),
              child: FittedBox(fit: BoxFit.contain, child: icon),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _verifyEvent() async {
    final current = event;
    if (current == null || _isVerifying) return;

    if (_isVerified) {
      AppFeedback.info('This event is already verified.');
      return;
    }

    setState(() => _isVerifying = true);
    try {
      final updated = await verifyEvent(current);
      if (!mounted) return;
      if (updated != null) {
        setState(() {
          event = updated;
          _lastUpdatedDisplay = _formatDateOnly(updated.updatedAt) ??
              _formatDateOnly(updated.createdAt);
        });
        _refreshHomeFeedsSilently();
        _loadEditHistory();
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  bool get _hasApplied {
    final eventId = event?.id;
    if (eventId == null) return false;
    final me = currentUserId();
    if (me != null &&
        event?.eventApplieds?.any((a) => a.userId == me) == true) {
      return true;
    }
    if (Get.isRegistered<AppliedEventController>()) {
      return Get.find<AppliedEventController>().hasApplied(eventId);
    }
    return false;
  }

  AppliedEventController _appliedController() {
    if (Get.isRegistered<AppliedEventController>()) {
      return Get.find<AppliedEventController>();
    }
    return Get.put(AppliedEventController());
  }

  Future<void> _applyToEvent() async {
    final eventId = event?.id;
    if (eventId == null || eventId.isEmpty) {
      AppFeedback.validation('This event is missing an ID. Please reopen it.');
      return;
    }
    if (_hasApplied || _isApplying) return;

    setState(() => _isApplying = true);
    final ok = await _appliedController().applyToEvent(eventId);
    if (!mounted) return;
    setState(() => _isApplying = false);

    if (ok) {
      // Refresh details so applicant avatars / counts update.
      await _fetchEventDetails();
      if (!mounted) return;
      Get.toNamed(AppRoutes.appliedSearchEventListScreen);
    }
  }

  Future<void> _confirmAndDeleteEvent() async {
    if (event == null) return;
    await deleteEventEverywhere(event!, popDetails: true);
  }

  double _parseMoney(dynamic raw) {
    if (raw == null) return 0;
    if (raw is num) return raw.toDouble();
    final cleaned = raw.toString().replaceAll(RegExp(r'[^0-9.\-]'), '');
    return double.tryParse(cleaned) ?? 0;
  }

  String _roundKey(Group group, Round round, int roundIndex) {
    final gId = group.id ?? group.name ?? 'g';
    final rId = round.id ?? '${round.roundType}_$roundIndex';
    return '$gId|$rId';
  }

  void _initCostSelection(EventModel e) {
    _includeCost = true;
    final lateFee = _parseMoney(e.schedule?.lateFee);
    _includeLateFee = lateFee > 0 || e.schedule?.hasFinalDeadline == true;
    _includedRoundKeys.clear();
    final groups = e.groups ?? [];
    for (final group in groups) {
      final rounds = group.rounds ?? [];
      for (var i = 0; i < rounds.length; i++) {
        _includedRoundKeys.add(_roundKey(group, rounds[i], i));
      }
    }
    _manualTotalOverride = false;
    _recalculateTotal(updateController: true);
  }

  /// Sum schedule cost/late fee + included round costs for the visible group(s).
  double _calculateEstimatedTotal() {
    if (event == null) return 0;
    double total = 0;

    if (_includeCost) {
      total += _parseMoney(event!.schedule?.cost);
    }
    if (_includeLateFee) {
      total += _parseMoney(event!.schedule?.lateFee);
    }

    final selected = _selectedGroup;
    for (final group in [if (selected != null) selected]) {
      // Only the rounds of the group picked in the dropdown are counted.
      final rounds = group.rounds ?? [];
      for (var i = 0; i < rounds.length; i++) {
        final round = rounds[i];
        final key = _roundKey(group, round, i);
        if (!_includedRoundKeys.contains(key)) continue;
        total += _parseMoney(round.cost);
        // Include round late fee when that round has a final deadline.
        if (round.hasFinalDeadline == true) {
          total += _parseMoney(round.lateFee);
        }
      }
    }
    return total;
  }

  void _recalculateTotal({bool updateController = true}) {
    final total = _calculateEstimatedTotal();
    _manualTotalOverride = false;
    if (updateController) {
      final text = total == total.roundToDouble()
          ? total.toInt().toString()
          : total.toStringAsFixed(2);
      _totalCostController.text = text;
    }
  }

  /// The signed-in user's own attended events and ranks, newest first.
  /// Records belong to the event's creator, so other viewers see none.
  List<PreviousEvent> get _myHistory {
    if (!_isOwner) return const [];
    final records = (event?.previousEvents ?? const <PreviousEvent>[])
        .where((r) => (r.recordName ?? '').trim().isNotEmpty)
        .toList();
    records.sort((a, b) {
      final ad = a.date, bd = b.date;
      if (ad == null && bd == null) return 0;
      if (ad == null) return 1;
      if (bd == null) return -1;
      return bd.compareTo(ad);
    });
    return records;
  }

  /// Edit history now opens from the contributors line instead of taking
  /// space at the bottom of the page.
  void _showEditHistory() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.75,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
            child: _editHistorySection(),
          ),
        ),
      ),
    );
  }

  /// Real profile images of everyone who updated or verified this event,
  /// read from the edit history. The avatars fill the line up to the "..."
  /// button at its end, which opens the edit history.
  Widget _contributorsRow() {
    final people = _contributors;
    final avatarRadius = 20.r;
    final step = 28.w;
    final moreButton = Material(
      color: AppColors.colorEDF2F4,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _showEditHistory,
        child: Tooltip(
          message: 'View edit history',
          child: SizedBox(
            width: 2 * avatarRadius,
            height: 2 * avatarRadius,
            child: Icon(Icons.more_horiz_rounded,
                size: 22.sp, color: AppColors.primaryColor),
          ),
        ),
      ),
    );

    final title = Text(
      people.isEmpty
          ? 'No one has contributed or verified this event yet'
          : 'Already contributed or verified by (${people.length}) '
              '${people.length == 1 ? 'user' : 'users'}',
      style: TextStyle(fontSize: 12.sp, color: AppColors.color414141),
    );

    if (people.isEmpty) {
      return Row(
        children: [
          Expanded(child: title),
          SizedBox(width: 8.w),
          moreButton,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        SizedBox(height: 10.h),
        LayoutBuilder(builder: (context, constraints) {
          // Room for the avatars: the whole line minus the "..." button.
          final room = constraints.maxWidth - 2 * avatarRadius - 8.w;
          final fit = room < 2 * avatarRadius
              ? 1
              : ((room - 2 * avatarRadius) / step).floor() + 1;
          // When not everyone fits, the last slot shows "+N".
          final showCount =
              people.length <= fit ? people.length : (fit - 1).clamp(0, fit);
          final extra = people.length - showCount;
          final slots = showCount + (extra > 0 ? 1 : 0);

          return Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 2 * avatarRadius + 4.h,
                  child: Stack(
                    children: [
                      for (var i = 0; i < showCount; i++)
                        Positioned(
                          left: i * step,
                          child: Tooltip(
                            message: _editorName(people[i]),
                            child: _profileAvatar(
                              rawUrl: people[i]['profilePicture']?.toString(),
                              radius: avatarRadius,
                            ),
                          ),
                        ),
                      if (extra > 0)
                        Positioned(
                          left: (slots - 1) * step,
                          child: CircleAvatar(
                            radius: avatarRadius,
                            backgroundColor: AppColors.colorEDF2F4,
                            child: Text(
                              '+$extra',
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: AppColors.color414141,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              moreButton,
            ],
          );
        }),
      ],
    );
  }

  /// Point 8: transparent record of every change, shown at the bottom of the
  /// event detail page.
  Widget _editHistorySection() {
    if (_isLoadingEditLogs && _editLogs.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(color: AppColors.colorEDF2F4, thickness: 1),
        SizedBox(height: 12.h),
        Text(
          'Edit history',
          style: GoogleFonts.poppins(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.color414141,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          'Anyone can improve this event. Every change is recorded here.',
          style: TextStyle(fontSize: 11.sp, color: AppColors.greyColor),
        ),
        SizedBox(height: 12.h),
        if (_editLogs.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: Text(
              'No edits yet.',
              style: TextStyle(fontSize: 12.sp, color: AppColors.greyColor),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _editLogs.length,
            separatorBuilder: (_, __) => SizedBox(height: 10.h),
            itemBuilder: (context, index) {
              final log = _editLogs[index];
              final editor = log['editor'] is Map
                  ? Map<String, dynamic>.from(log['editor'] as Map)
                  : null;
              final when = _formatDateOnly(log['createdAt']) ?? '';
              final version = log['version']?.toString() ?? '';

              return Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: AppColors.colorEDF2F4,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _profileAvatar(
                      rawUrl: editor?['profilePicture']?.toString(),
                      radius: 16.r,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _editorName(editor),
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.color414141,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            _changedFieldsLabel(log['changedFields']),
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: AppColors.color414141,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          when,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: AppColors.greyColor,
                          ),
                        ),
                        if (version.isNotEmpty)
                          Text(
                            'v$version',
                            style: TextStyle(
                              fontSize: 10.sp,
                              color: AppColors.greyColor,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _editableCheckBox({
    required bool checked,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: checked ? Colors.blueGrey : Colors.transparent,
          shape: BoxShape.rectangle,
          border: Border.all(color: Colors.blueGrey),
          borderRadius: BorderRadius.circular(4),
        ),
        padding: const EdgeInsets.all(4),
        child: Icon(
          Icons.check,
          color: checked ? Colors.white : Colors.transparent,
          size: 10,
        ),
      ),
    );
  }

  String? _formatDateOnly(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) {
      return AppDateFormat.date(value);
    }
    final raw = value.toString().trim();
    if (raw.isEmpty) return null;
    final parsed = DateTime.tryParse(raw);
    if (parsed != null) {
      return AppDateFormat.date(parsed);
    }
    // Fallback for ISO strings like 2026-06-22T09:28:46.091Z
    if (raw.length >= 10 && RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(raw)) {
      return raw.substring(0, 10);
    }
    return null;
  }

  Future<void> _fetchEventDetails({bool force = false}) async {
    final dynamic args = Get.arguments;
    String? eventId;
    EventModel? argEvent;

    if (args is EventModel) {
      eventId = args.id;
      argEvent = args;
      _lastUpdatedDisplay =
          _formatDateOnly(args.updatedAt) ?? _formatDateOnly(args.createdAt);
    } else if (args is String) {
      eventId = args;
    } else if (args is Map) {
      eventId = args['id']?.toString() ?? args['eventId']?.toString();
      _lastUpdatedDisplay = _formatDateOnly(
            args['updatedAt'] ?? args['updated_at'],
          ) ??
          _formatDateOnly(args['createdAt'] ?? args['created_at']);
    }

    if (eventId == null) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        error = 'No event ID provided';
      });
      return;
    }

    final cache =
        Get.isRegistered<ContentCache>() ? ContentCache.to : null;
    final cached = cache?.getEvent(eventId);

    // Show cached / route argument immediately — stay on the same post.
    final seed = cached ?? argEvent ?? event;
    if (seed != null && !force) {
      if (!mounted) return;
      setState(() {
        event = seed;
        isLoading = false;
        error = null;
        _initCostSelection(seed);
      });
      // Don't re-store the seed: it may be a thin list copy and would
      // replace a full detail entry.
      // Only skip network when cache is fresh AND we already know the creator
      // (otherwise Edit/Delete stay hidden because ownership can't be resolved).
      final ownershipReady = (seed.creator?.id?.isNotEmpty == true) ||
          (seed.creatorId?.isNotEmpty == true);
      if (cache != null &&
          cache.isFreshDetail(eventId) &&
          cached != null &&
          ownershipReady) {
        _loadEditHistory();
        return;
      }
      // Soft refresh in background (no skeleton).
      await _loadEventFromApi(eventId, showLoader: false);
      _loadEditHistory();
      return;
    }

    await _loadEventFromApi(eventId, showLoader: event == null);
    _loadEditHistory();
  }

  Future<void> _loadEventFromApi(
    String eventId, {
    required bool showLoader,
  }) async {
    if (showLoader && mounted) {
      setState(() {
        isLoading = true;
        error = null;
      });
    }

    try {
      final apiService = Get.find<ApiService>();
      final response = await apiService.get(
        ApiConstants.getEventsDetails.replaceAll(':eventId', eventId),
      );
      if (!mounted) return;

      if (response['success'] == true) {
        final rawData = response['data'];
        final Map<String, dynamic> data = rawData is Map<String, dynamic>
            ? rawData
            : Map<String, dynamic>.from(rawData as Map);

        final parsedEvent = EventModel.fromJson(data);
        final updatedFromApi = _formatDateOnly(
          parsedEvent.updatedAt ??
              data['updatedAt'] ??
              data['updated_at'] ??
              parsedEvent.createdAt ??
              data['createdAt'] ??
              data['created_at'],
        );

        if (Get.isRegistered<ContentCache>()) {
          ContentCache.to.putEvent(parsedEvent, isDetail: true);
        }

        setState(() {
          event = parsedEvent;
          _lastUpdatedDisplay = updatedFromApi ??
              _formatDateOnly(parsedEvent.updatedAt) ??
              _formatDateOnly(parsedEvent.createdAt) ??
              _lastUpdatedDisplay;
          isLoading = false;
          error = null;
          _initCostSelection(parsedEvent);
        });
      } else if (event == null) {
        setState(() {
          error = response['message']?.toString() ??
              'Could not load this event. It may have been removed.';
          isLoading = false;
        });
      } else if (mounted) {
        setState(() => isLoading = false);
      }
    } catch (e) {
      if (!mounted) return;
      if (event != null) {
        setState(() => isLoading = false);
        return;
      }
      final raw = e.toString().toLowerCase();
      final friendly = raw.contains('not found')
          ? 'This event is no longer available. It may have been deleted.'
          : 'Could not load this event right now. Please try again.';
      setState(() {
        error = friendly;
        isLoading = false;
      });
    }
  }

  Future<void> _openEditAndVerify() async {
    final current = event;
    if (current == null) return;
    final result = await openEventEditor(current);
    if (!mounted) return;
    if (result is EventModel) {
      setState(() {
        event = result;
        _lastUpdatedDisplay = _formatDateOnly(result.updatedAt) ??
            _formatDateOnly(result.createdAt);
        _initCostSelection(result);
      });
      if (Get.isRegistered<ContentCache>()) {
        ContentCache.to.putEvent(result);
      }
      AppFeedback.success('Event updated successfully.');
      _refreshHomeFeedsSilently();
    } else if (result == true) {
      AppFeedback.success('Event updated successfully.');
      await _fetchEventDetails(force: true);
      _refreshHomeFeedsSilently();
    } else {
      _fetchEventDetails();
    }
  }

  void _refreshHomeFeedsSilently() {
    if (!Get.isRegistered<HomeController>()) return;
    final home = Get.find<HomeController>();
    home.fetchTodayEvents();
    home.fetchUpcomingEvents();
    home.fetchHistoryEvents();
    home.fetchCreatedEvents();
  }

  Widget _profileAvatar({
    required String? rawUrl,
    required double radius,
  }) {
    final size = radius * 2;
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: Colors.grey[200],
        child: AppRemoteImage(
          url: rawUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorWidget: Image.asset(
            AppImages.logo,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return AppDateFormat.date(date);
  }

  String _formatTime(DateTime? date) {
    if (date == null) return 'N/A';
    return AppDateFormat.time(date);
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading && event == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Event Details',
              style: GoogleFonts.poppins(
                  fontSize: 18.sp, fontWeight: FontWeight.w500)),
          centerTitle: true,
        ),
        body: const EventDetailsSkeleton(),
      );
    }

    if (error != null && event == null) {
      return Scaffold(body: Center(child: Text(error!, style: const TextStyle(color: Colors.red))));
    }

    if (event == null) {
      return const Scaffold(body: Center(child: Text('Event not found')));
    }

    final schedule = event!.schedule;
    final program = event!.program;
    final creator = event!.creator;

    return Scaffold(
      //=======================> App Bar Section <============================
      appBar: AppBar(
        scrolledUnderElevation: 0,
        leading: Padding(
          padding: EdgeInsets.only(left: 8.w),
          child: IconButton(
            icon: Icon(Icons.arrow_back_ios, color: Colors.black, size: 18.w),
            onPressed: () {
              Get.back();
            },
          ),
        ),
        title: Text('Event Details',
            style: GoogleFonts.poppins(
                fontSize: 18.sp,
                fontWeight: FontWeight.w500,
                color: AppColors.blackColor)),
        centerTitle: true,
      ),
      //=======================> Body Section <============================
      body: PullToRefresh(
        onRefresh: () => _fetchEventDetails(force: true),
        child: SingleChildScrollView(
        physics: PullToRefresh.alwaysScrollable(),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              //=======================> Event Image Section <============================
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16.r),
                    child: EventCoverImage(
                      url: event!.coverImage,
                      height: 180.h,
                      width: 345.w,
                      borderRadius: 16.r,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),
              // The event name is the link to the event portal (when one is
              // saved); tapping it opens the portal in the browser.
              Builder(builder: (_) {
                // Registration portal first; fall back to the event portal.
                final reg = event!.registrationPortal?.trim() ?? '';
                final portal =
                    reg.isNotEmpty ? reg : (event!.eventPortal?.trim() ?? '');
                final hasPortal = portal.isNotEmpty;
                final color =
                    hasPortal ? AppColors.primaryColor : Colors.black;
                // Link icon on the left of the title opens the registration
                // portal (client comment 12-31); the title opens it too.
                return GestureDetector(
                  onTap: hasPortal ? () => _openLink(portal) : null,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hasPortal)
                        Padding(
                          padding: EdgeInsets.only(right: 8.w, top: 1.h),
                          child: Icon(Icons.link_rounded,
                              size: 22.sp, color: color),
                        ),
                      Expanded(
                        child: Text(
                          event!.eventName ?? 'Unknown Event',
                          style: AppStyles.headTitle().copyWith(
                            fontSize: 15.sp,
                            color: color,
                            decoration: hasPortal
                                ? TextDecoration.underline
                                : TextDecoration.none,
                            decorationColor: color,
                            decorationThickness: 1.0,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              SizedBox(height: 16.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      // Shared community platform: any signed-in user may edit
                      // any event. Only the creator can delete it.
                      _roundAction(
                        tooltip: 'Edit event',
                        onTap: _openEditAndVerify,
                        icon: SvgPicture.asset(AppIcons.editIcon),
                      ),
                      SizedBox(width: 10.w),
                      // Verify: any signed-in user can confirm the event is
                      // still active and its details are accurate. Same round
                      // style as Edit; a shield-check ("verified" badge) icon that
                      // turns green once the event is verified.
                      _roundAction(
                        tooltip: _isVerified ? 'Verified' : 'Verify this event',
                        onTap: _isVerifying ? null : _verifyEvent,
                        icon: _isVerifying
                            ? SizedBox(
                                width: 18.w,
                                height: 18.w,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primaryColor,
                                ),
                              )
                            : SvgPicture.asset(
                                AppIcons.shieldIcon,
                                colorFilter: ColorFilter.mode(
                                  _isVerified ? _verifiedGreen : _actionIconColor,
                                  BlendMode.srcIn,
                                ),
                              ),
                      ),
                    ],
                  ),
                  _roundAction(
                    tooltip: 'Share event',
                    onTap: _shareEventLink,
                    icon: SvgPicture.asset(AppIcons.share),
                  ),
                ],
              ),
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 12.h),
                            _buildInfoRow('Program', program?.name ?? 'N/A'),
                            SizedBox(height: 17.h),
                            _buildInfoRow('Type', schedule?.eventType ?? 'N/A'),
                            SizedBox(height: 17.h),
                            _buildInfoRow('Location', event!.location ?? 'N/A'),
                            SizedBox(height: 18.h),
                            _buildInfoRowWithDateTime(
                                'Deadline',
                                _formatDate(schedule?.deadline),
                                _formatTime(schedule?.deadline)),
                            SizedBox(height: 18.h),
                            _buildInfoRow('Final Deadline', _formatDate(schedule?.finalDeadline)),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 12.h),
                            _buildInfoRow('Competition Level', schedule?.competitionLevel ?? 'N/A'),
                            SizedBox(height: 17.h),
                            _buildInfoRowWithDateTime(
                                'Registration Open',
                                _formatDate(schedule?.registrationDate),
                                _formatTime(schedule?.registrationDate)),
                            SizedBox(height: 17.h),
                            _buildInfoRow('Repeat Function', event!.repeatConfig?.frequency ?? 'Never'),
                            SizedBox(height: 18.h),
                            _buildInfoRowWithCheck(
                              'Cost',
                              '\$${schedule?.cost ?? '0'}',
                              checked: _includeCost,
                              onChanged: () {
                                setState(() {
                                  _includeCost = !_includeCost;
                                  _recalculateTotal();
                                });
                              },
                            ),
                            SizedBox(height: 18.h),
                            _buildInfoRowWithCheck(
                              'Late Fee',
                              '\$${schedule?.lateFee ?? '0'}',
                              checked: _includeLateFee,
                              onChanged: () {
                                setState(() {
                                  _includeLateFee = !_includeLateFee;
                                  _recalculateTotal();
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                ],
              ),
              SizedBox(height: 24.h),
              Text(AppStrings.description,
                  style: AppStyles.formLabel()),
              SizedBox(height: 8.h),
              Text(
                event!.description ?? 'No description available',
                maxLines: 20,
                textAlign: TextAlign.start,
                style: AppStyles.fieldContent(color: AppColors.color414141),
              ),
              SizedBox(height: 16.h),
              Text(AppStrings.note,
                  style: AppStyles.formLabel()),
              SizedBox(height: 8.h),
              Text(
                event!.note ?? 'No note available',
                maxLines: 20,
                textAlign: TextAlign.start,
                style: AppStyles.fieldContent(color: AppColors.color414141),
              ),
              // Organizer is already shown at the bottom (Created By) and the
              // event portal opens from the event name, so only the
              // registration portal is listed here.
              _linkSection('Registration Portal', event!.registrationPortal),
              SizedBox(height: 20.h),
              if (_groups.isNotEmpty)
              InputDecorator(
                decoration: InputDecoration(
                  fillColor: AppColors.fillColor,
                  border: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.buttonColor, width: 1.w),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.buttonColor, width: 1.w),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.buttonColor, width: 1.w),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12.w),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    padding: EdgeInsets.symmetric(vertical: 5.h),
                    iconDisabledColor: AppColors.primaryColor,
                    iconEnabledColor: AppColors.primaryColor,
                    isExpanded: true,
                    value: _selectedGroupIndex.clamp(0, _groups.length - 1),
                    style: AppStyles.fontSize14(
                        color: Colors.black, fontWeight: FontWeight.w600),
                    icon: SvgPicture.asset(
                      AppIcons.downArrowIcon,
                      width: 16.w,
                      color: AppColors.blackColor,
                    ),
                    items: [
                      for (var i = 0; i < _groups.length; i++)
                        DropdownMenuItem<int>(
                          value: i,
                          child: Text(
                            _groupLabel(_groups[i]),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (int? index) {
                      if (index == null) return;
                      setState(() {
                        _selectedGroupIndex = index;
                        _recalculateTotal();
                      });
                    },
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              if (_selectedGroup != null)
                ...[_selectedGroup!].map((group) {
                  return Padding(
                    padding: EdgeInsets.only(bottom: 12.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if ((group.rounds ?? const []).isEmpty)
                          Text(
                            'No rounds in this group yet',
                            style: TextStyle(
                                fontSize: 12.sp, color: AppColors.color808080),
                          ),
                        if (group.rounds != null)
                          ...group.rounds!.asMap().entries.map((entry) {
                            final roundIndex = entry.key;
                            final round = entry.value;
                            final key = _roundKey(group, round, roundIndex);
                            final isIncluded =
                                _includedRoundKeys.contains(key);
                            return Padding(
                              padding: EdgeInsets.only(bottom: 14.h),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      SvgPicture.asset(
                                        AppIcons.myEventIcon,
                                        color: AppColors.primaryColor,
                                      ),
                                      SizedBox(width: 8.w),
                                      Expanded(
                                        child: Text(
                                          round.roundType ?? 'Round',
                                          style: TextStyle(
                                            fontSize: 14.sp,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 10.h),
                                  Padding(
                                    padding: EdgeInsets.only(left: 4.w),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Row(
                                                children: [
                                                  SvgPicture.asset(
                                                      AppIcons.dotIconForFamily),
                                                  SizedBox(width: 5.w),
                                                  Flexible(
                                                    child: Text.rich(
                                                      TextSpan(
                                                        children: [
                                                          TextSpan(
                                                            text: 'Deadline: ',
                                                            style: AppStyles
                                                                .fontSize12(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                          ),
                                                          TextSpan(
                                                            text: _formatDate(
                                                                round.deadline),
                                                            style: AppStyles
                                                                .fontSize12(),
                                                          ),
                                                        ],
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow
                                                          .ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            SizedBox(width: 8.w),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                SvgPicture.asset(
                                                    AppIcons.dotIconForFamily),
                                                SizedBox(width: 5.w),
                                                Text(
                                                  'Cost: \$${round.cost ?? '0'}',
                                                  style: AppStyles.fontSize12(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                SizedBox(width: 8.w),
                                                // Include check box right behind the amount.
                                                _editableCheckBox(
                                                  checked: isIncluded,
                                                  onTap: () {
                                                    setState(() {
                                                      if (isIncluded) {
                                                        _includedRoundKeys.remove(key);
                                                      } else {
                                                        _includedRoundKeys.add(key);
                                                      }
                                                      _recalculateTotal();
                                                    });
                                                  },
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        SizedBox(height: 8.h),
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            SvgPicture.asset(
                                                AppIcons.dotIconForFamily),
                                            SizedBox(width: 5.w),
                                            Expanded(
                                              child: Text.rich(
                                                TextSpan(
                                                  children: [
                                                    TextSpan(
                                                      text: 'Description: ',
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontSize: 12.sp,
                                                      ),
                                                    ),
                                                    TextSpan(
                                                      text: round.description ??
                                                          'N/A',
                                                      style: AppStyles
                                                          .fontSize12(),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  );
                }),
              SizedBox(height: 8.h),
              // ── Previous Events / History ──────────────────────────
              // History = only the events and ranks the signed-in user
              // personally attended (the records they entered on their own
              // event). With no records, nothing is shown at all.
              if (_myHistory.isNotEmpty) ...[
                const Divider(thickness: 1, color: Color(0xFFD0D5D8)),
                SizedBox(height: 12.h),
                Text(
                  'History',
                  style:
                      AppStyles.formLabel(),
                ),
                SizedBox(height: 8.h),
                ..._myHistory.map((prev) {
                  final yearStr =
                      prev.date != null ? prev.date!.year.toString() : '';
                  final record = prev.recordName ?? '';
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 4.h),
                    child: Row(
                      children: [
                        SvgPicture.asset(AppIcons.dotIconForFamily),
                        SizedBox(width: 4.w),
                        Flexible(
                          child: Text(
                            yearStr.isNotEmpty
                                ? '$yearStr - $record'
                                : record,
                            style: AppStyles.fieldContent(
                                color: AppColors.color414141),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                SizedBox(height: 12.h),
              ],
              const Divider(thickness: 1, color: Color(0xFFD0D5D8)),
              SizedBox(height: 16.h),
              Text(
                'Estimation Total Cost',
                style: AppStyles.formLabel(),
              ),
              SizedBox(height: 8.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: AppColors.fillColor,
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color: _isEditingTotal
                        ? AppColors.buttonColor
                        : AppColors.colorC8D7DE.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      '\$',
                      style: AppStyles.fontSize14(
                        color: AppColors.color414141,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Expanded(
                      child: TextField(
                        controller: _totalCostController,
                        enabled: _isEditingTotal,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: AppStyles.fontSize14(
                          color: AppColors.color414141,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onChanged: (_) {
                          _manualTotalOverride = true;
                        },
                        onSubmitted: (_) {
                          setState(() => _isEditingTotal = false);
                        },
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _isEditingTotal = !_isEditingTotal;
                          if (!_isEditingTotal) {
                            _manualTotalOverride = true;
                          }
                        });
                      },
                      child: Padding(
                        padding: EdgeInsets.all(4.w),
                        child: SvgPicture.asset(
                          AppIcons.editIcon,
                          height: 14.w,
                          width: 14.w,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20.h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'Created By',
                    style: GoogleFonts.poppins(
                      fontSize: 12.sp,
                      color: AppColors.color414141,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  _profileAvatar(
                    rawUrl: creator?.profilePicture,
                    radius: 22.r,
                  ),
                  const Spacer(),
                  Text(
                    'Updated\n${_lastUpdatedDisplay ?? 'N/A'}',
                    textAlign: TextAlign.right,
                    style: GoogleFonts.poppins(
                      fontSize: 12.sp,
                      color: AppColors.color414141,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),
              _contributorsRow(),
              SizedBox(height: 8.h),
              Text(
                'Latest active ${_formatDate(event!.updatedAt)}',
                style: TextStyle(
                    fontSize: 12.sp, color: AppColors.color414141),
              ),
              SizedBox(height: 24.h),
              // Edit & Verify (anyone) and Apply share one line.
              Row(
                children: [
                  Expanded(
                    child: CustomButton(
                      borderColor: AppColors.buttonColor,
                      onTap: _openEditAndVerify,
                      text: "Edit & Verify",
                      color: AppColors.fillColor,
                      textColor: Colors.black,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: CustomButton(
                      onTap: _applyToEvent,
                      loading: _isApplying,
                      enabled: !_hasApplied,
                      text: _hasApplied ? "Applied" : "Apply",
                      textColor: Colors.white,
                      color: _hasApplied
                          ? AppColors.greyColor
                          : AppColors.buttonColor,
                      borderColor: _hasApplied
                          ? AppColors.greyColor
                          : AppColors.buttonColor,
                    ),
                  ),
                ],
              ),
              // Only the event creator sees (and can use) Delete.
              if (_isOwner) ...[
                SizedBox(height: 12.h),
                CustomButton(
                  color: AppColors.colorD9A951,
                  borderColor: AppColors.colorD9A951,
                  textColor: AppColors.white,
                  onTap: _confirmAndDeleteEvent,
                  text: 'Delete',
                ),
              ],
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
      ),
    );
  }

  /// A saved link (registration portal). Tapping opens it in the
  /// browser; plain text without a scheme gets https:// added.
  Widget _linkSection(String title, String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppStyles.formLabel()),
          SizedBox(height: 8.h),
          GestureDetector(
            onTap: () => _openLink(text),
            child: Text(
              text,
              style: AppStyles.fieldContent(color: AppColors.primaryColor)
                  .copyWith(
                decoration: TextDecoration.underline,
                decorationColor: AppColors.primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openLink(String text) async {
    final withScheme = text.contains('://') ? text : 'https://$text';
    final uri = Uri.tryParse(withScheme);
    var opened = false;
    if (uri != null && uri.host.isNotEmpty) {
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
    if (!opened) {
      await Clipboard.setData(ClipboardData(text: text));
      Fluttertoast.showToast(msg: 'Could not open the link. It was copied.');
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(children: [
          SizedBox(height: 4.h),
          SvgPicture.asset(AppIcons.dotIconForFamily, height: 12.h, width: 12.h)
        ]),
        SizedBox(width: 5.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppStyles.formLabel()),
              SizedBox(height: 5.h),
              Text(value, style: AppStyles.fieldContent(color: Colors.grey.shade600)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRowWithDateTime(String label, String date, String time) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(children: [
          SizedBox(height: 4.h),
          SvgPicture.asset(AppIcons.dotIconForFamily, height: 12.h, width: 12.h)
        ]),
        SizedBox(width: 5.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppStyles.formLabel()),
              SizedBox(height: 5.h),
              Row(children: [
                Text(date, style: AppStyles.fieldContent(color: Colors.grey.shade600)),
                SizedBox(width: 5.w),
                Text(time, style: AppStyles.fieldContent(color: Colors.grey.shade600)),
              ]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRowWithCheck(
    String label,
    String value, {
    required bool checked,
    required VoidCallback onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(children: [
              SizedBox(height: 4.h),
              SvgPicture.asset(AppIcons.dotIconForFamily, height: 12.h, width: 12.h)
            ]),
            SizedBox(width: 5.w),
            Expanded(
              child: Text(label, style: AppStyles.formLabel()),
            ),
          ],
        ),
        SizedBox(height: 5.h),
        // The include check box sits at the screen edge, in line with the
        // round cost check boxes below (client comment 12-31).
        Padding(
          padding: EdgeInsets.only(left: 17.w),
          child: Row(
            children: [
              Text(value, style: AppStyles.fieldContent(color: Colors.grey.shade600)),
              const Spacer(),
              _editableCheckBox(checked: checked, onTap: onChanged),
            ],
          ),
        ),
      ],
    );
  }
}
