import 'package:event_sharing/controllers/auth_controller.dart';
import 'package:event_sharing/controllers/event_controller.dart';
import 'package:event_sharing/controllers/family_controller.dart';
import 'package:event_sharing/helpers/family_member_options.dart';
import 'package:event_sharing/helpers/route.dart';
import 'package:event_sharing/models/event_model.dart';
import 'package:event_sharing/models/family_model.dart';
import 'package:event_sharing/models/home_event_model.dart';
import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/app_icons.dart';
import 'package:event_sharing/services/api_service.dart';
import 'package:event_sharing/utils/api_constants.dart';
import 'package:event_sharing/views/base/event_cover_image.dart';
import 'package:event_sharing/views/screen/Home/InnerWidget/eventCard_widget.dart';
import 'package:event_sharing/views/screen/Home/addBottomSheet/addBottomSheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarWithDropdown extends StatefulWidget {
  /// Extra widgets shown on the same line as the calendar's family filter
  /// (the home screen puts its own event filter and the + button here).
  final List<Widget> actions;

  const CalendarWithDropdown({super.key, this.actions = const []});

  @override
  _CalendarWithDropdownState createState() => _CalendarWithDropdownState();
}

class _CalendarWithDropdownState extends State<CalendarWithDropdown> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;

  final EventController _eventController = Get.find<EventController>();

  final List<String> _months = const [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ];

  late int _selectedMonthIndex;
  late int _selectedYear;

  /// Year of the family's first event (from the API); null until loaded or
  /// when the family has no events yet.
  int? _firstEventYear;

  /// Year list: from the family's first event to the current year + 10.
  int get _firstYear {
    final now = DateTime.now().year;
    final first = _firstEventYear ?? now;
    return first < now ? first : now;
  }

  int get _lastYear => DateTime.now().year + 10;

  List<int> get _years =>
      List<int>.generate(_lastYear - _firstYear + 1, (i) => _firstYear + i);

  /// Which of the selected date's events is on screen.
  int _pagerIndex = 0;
  final PageController _pageController = PageController();

  Map<DateTime, List<HomeEventModel>> _eventsMap = {};
  Map<DateTime, List<EventModel>> _feedEventsMap = {};

  /// Current (today) highlight — soft blue circle
  static final Color _todayFill = AppColors.colorA4B9DE;

  /// Selected / tapped date highlight — brand primary circle (different from today)
  static final Color _selectedFill = AppColors.primaryColor;

  final FamilyController _familyController = Get.find<FamilyController>();

  /// userId of the family member the calendar is filtered by.
  /// Empty string means "Self" (the logged-in user).
  String _selectedUserId = '';

  /// Members of all the user's families, kept separate from
  /// [FamilyController.familyMembers] so opening a family on another screen
  /// does not change this filter.
  List<FamilyMemberModel> _allFamilyMembers = [];

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
    _selectedMonthIndex = _focusedDay.month;
    _selectedYear = _focusedDay.year;
    _eventController.fetchHomeEvents();
    _eventController.fetchCalendarEvents(userId: _selectedUserId);
    _loadFamilyMembers();
    _loadFirstEventYear();
    // Right after login the first request can fail before the session is
    // ready; reload whenever the app's family list changes (the home screen
    // and Family screens refresh it), so the filter catches up.
    _familiesWorker =
        ever(_familyController.families, (_) => _loadFamilyMembers());
  }

  Worker? _familiesWorker;

  @override
  void dispose() {
    _familiesWorker?.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadFirstEventYear() async {
    try {
      final response =
          await Get.find<ApiService>().get(ApiConstants.familyFirstEventYear);
      int? year;
      if (response is Map && response['success'] == true) {
        final data = response['data'];
        if (data is Map) year = int.tryParse((data['firstYear'] ?? '').toString());
      }
      if (!mounted || year == null) return;
      setState(() => _firstEventYear = year);
    } catch (_) {
      // Falls back to the current year.
    }
  }

  /// The filter lists the members of every family the user belongs to. With no
  /// family (or no members yet) it shows only the current user, as "Self".
  Future<void> _loadFamilyMembers() async {
    try {
      final members = await _familyController.fetchAllMyFamilyMembers();
      if (!mounted) return;
      setState(() {
        _allFamilyMembers = members;
        // "All" follows the new member list.
        if (_isAll) {
          _eventController.fetchCalendarEventsForAll(_memberIdsForAll());
          return;
        }
        // The selected person may have left the family: fall back to "Self".
        if (_selectedUserId.isNotEmpty &&
            !members.any((m) => m.userId == _selectedUserId)) {
          _selectedUserId = '';
          _eventController.fetchCalendarEvents(userId: '');
        }
      });
    } catch (_) {
      // The calendar still works with just "Self".
    }
  }

  List<FamilyMemberOption> _memberOptions() =>
      familyMemberOptions(_allFamilyMembers);

  /// Logged-in user's id, used to keep them out of the family-member list.
  String _currentUserId() {
    try {
      return (Get.find<AuthController>().userProfile.value?['id'] ?? '')
          .toString()
          .trim();
    } catch (_) {
      return '';
    }
  }

  Future<void> _onMemberChanged(String userId) async {
    if (userId == _selectedUserId) return;
    setState(() => _selectedUserId = userId);
    if (userId == EventController.allMembersId) {
      await _eventController.fetchCalendarEventsForAll(_memberIdsForAll());
    } else {
      await _eventController.fetchCalendarEvents(userId: userId);
    }
  }

  /// "All" is chosen: everyone's events, each in its person's colour.
  bool get _isAll => _selectedUserId == EventController.allMembersId;

  List<String> _memberIdsForAll() => _memberOptions()
      .map((o) => o.userId)
      .where((id) => id.isNotEmpty)
      .toList();

  /// Colour of [ownerId] ('' or the user's own id = Self).
  Color _ownerColor(String ownerId) {
    final me = _currentUserId();
    final id = (ownerId.isNotEmpty && ownerId == me) ? '' : ownerId;
    return familyMemberColorFor(_memberOptions(), id);
  }

  /// Who [event] belongs to ('' = Self).
  List<String> _ownersOf(Object event) {
    if (event is HomeEventModel) return [event.ownerUserId];
    if (event is EventModel) {
      final owners = _eventController.calendarEventOwners[event.id ?? ''];
      if (owners != null && owners.isNotEmpty) return owners;
    }
    return const [''];
  }

  /// Card background: the owner's colour under "All", else the chosen person's.
  Color _colorForEvent(Object event) =>
      _isAll ? _ownerColor(_ownersOf(event).first) : _selectedMemberColor;

  /// Three small overlapping dots: the "All" marker.
  Widget _allDots(double size, {Color? borderColor}) {
    return SizedBox(
      width: size * 2.2,
      height: size,
      child: Stack(
        children: List.generate(
          3,
          (i) => Positioned(
            left: i * size * 0.6,
            child: familyMemberDot(familyMemberColor(i),
                size: size, borderColor: borderColor),
          ),
        ),
      ),
    );
  }

  /// Colour of the person chosen in the filter; event cards use it.
  Color get _selectedMemberColor =>
      familyMemberColorFor(_memberOptions(), _selectedUserId);

  Widget _relationFilter() {
    final options = _memberOptions();
    final current = options.firstWhere(
      (o) => o.userId == _selectedUserId,
      orElse: () => options.first,
    );

    // Only one option (no family members) — show a plain, non-tappable chip.
    if (options.length == 1) {
      return Container(
        height: 26.h,
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        decoration: BoxDecoration(
          color: AppColors.primaryColor,
          borderRadius: BorderRadius.circular(6.r),
        ),
        // widthFactor keeps the chip as wide as its text, not the whole row.
        child: Center(
          widthFactor: 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              familyMemberDot(familyMemberColor(0),
                  size: 12.w, borderColor: Colors.white),
              SizedBox(width: 6.w),
              Text(
                current.label,
                style: TextStyle(color: Colors.white, fontSize: 11.sp),
              ),
            ],
          ),
        ),
      );
    }

    return PopupMenuButton<String>(
      tooltip: 'Filter calendar by family member',
      position: PopupMenuPosition.under,
      onSelected: _onMemberChanged,
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: EventController.allMembersId,
          child: Row(
            children: [
              if (_isAll)
                Icon(Icons.check, size: 16.sp, color: AppColors.primaryColor)
              else
                SizedBox(width: 16.sp),
              SizedBox(width: 8.w),
              _allDots(10.w),
              SizedBox(width: 8.w),
              Text('All', style: TextStyle(fontSize: 13.sp)),
            ],
          ),
        ),
        ...options
          .asMap()
          .entries
          .map((entry) => (option: entry.value, color: familyMemberColor(entry.key)))
          .map(
            (e) => PopupMenuItem<String>(
              value: e.option.userId,
              child: Row(
                children: [
                  if (e.option.userId == _selectedUserId)
                    Icon(Icons.check,
                        size: 16.sp, color: AppColors.primaryColor)
                  else
                    SizedBox(width: 16.sp),
                  SizedBox(width: 8.w),
                  familyMemberDot(e.color, size: 10.w),
                  SizedBox(width: 8.w),
                  Flexible(
                    child: Text(
                      e.option.label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13.sp),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
      child: Container(
        height: 26.h,
        constraints: BoxConstraints(maxWidth: 160.w),
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        decoration: BoxDecoration(
          color: AppColors.primaryColor,
          borderRadius: BorderRadius.circular(6.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isAll)
              _allDots(12.w, borderColor: Colors.white)
            else
              familyMemberDot(_selectedMemberColor,
                  size: 12.w, borderColor: Colors.white),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                _isAll ? 'All' : current.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white, fontSize: 11.sp),
              ),
            ),
            Icon(Icons.arrow_drop_down, color: Colors.white, size: 16.sp),
          ],
        ),
      ),
    );
  }

  DateTime _dayKey(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day);

  int _getEventCountForDay(DateTime day) {
    final key = _dayKey(day);
    return (_eventsMap[key]?.length ?? 0) + (_feedEventsMap[key]?.length ?? 0);
  }

  List<Object> _getEventsForDay(DateTime day) {
    final key = _dayKey(day);
    return [
      ...(_eventsMap[key] ?? const <HomeEventModel>[]),
      ...(_feedEventsMap[key] ?? const <EventModel>[]),
    ];
  }

  void _jumpToMonthYear(int month, int year) {
    final day =
        (_selectedDay?.day ?? 1).clamp(1, DateTime(year, month + 1, 0).day);
    setState(() {
      _selectedMonthIndex = month;
      _selectedYear = year;
      _focusedDay = DateTime(year, month, day);
      _selectedDay = DateTime(year, month, day);
      _resetPager();
    });
  }

  /// Circle day cell — not rounded square.
  Widget _dayCell({
    required DateTime day,
    required bool isToday,
    required bool isSelected,
  }) {
    final eventCount = _getEventCountForDay(day);
    final hasEvents = eventCount > 0;
    // "All": one dot per person with events that day, in their colour (max 3).
    final List<Color> allColors = [];
    if (_isAll && hasEvents) {
      for (final e in _getEventsForDay(day)) {
        for (final owner in _ownersOf(e)) {
          final c = _ownerColor(owner);
          if (!allColors.contains(c)) allColors.add(c);
        }
      }
    }
    // One person shown: a single dot, however many events they have that
    // day (client comment 12-31).
    final dotCount = _isAll
        ? (allColors.length > 3 ? 3 : allColors.length)
        : (eventCount > 0 ? 1 : 0);

    Color? fill;
    Color textColor = Colors.black;
    Border? border;

    if (isSelected) {
      fill = _selectedFill;
      textColor = Colors.white;
    } else if (isToday) {
      fill = _todayFill;
      textColor = Colors.black;
    }

    // Today that is also selected: primary fill + today ring so both states show
    if (isSelected && isToday) {
      border = Border.all(color: _todayFill, width: 2.5);
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 36.w,
          height: 36.w,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: border,
          ),
          child: Text(
            '${day.day}',
            style: TextStyle(
              fontSize: 14.sp,
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(height: 2.h),
        SizedBox(
          height: 6.h,
          child: hasEvents
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    dotCount,
                    (index) => Container(
                      margin: EdgeInsets.symmetric(horizontal: 1.w),
                      height: 5.h,
                      width: 5.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isAll
                            ? allColors[index]
                            : _selectedMemberColor,
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  /// Events of the selected date, one card at a time. Translucent arrows on
  /// the sides move between them when the date has more than one event.
  Widget _selectedDayPager(List<Object> events) {
    final index = _pagerIndex.clamp(0, events.length - 1);
    return Padding(
      padding: EdgeInsets.only(top: 12.h),
      child: SizedBox(
        height: 125.h,
        child: Stack(
          alignment: Alignment.center,
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: events.length,
              onPageChanged: (i) => setState(() => _pagerIndex = i),
              // With more than one event, leave room at the sides so the
              // arrows do not cover the card's text or its "more" button.
              itemBuilder: (context, i) => Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: events.length > 1 ? 26.w : 0),
                child: _dayEventCard(events[i]),
              ),
            ),
            if (events.length > 1 && index > 0)
              Positioned(
                left: 0,
                child: _pagerArrow(
                  icon: Icons.chevron_left_rounded,
                  onTap: () => _goToPage(index - 1),
                ),
              ),
            if (events.length > 1 && index < events.length - 1)
              Positioned(
                right: 0,
                child: _pagerArrow(
                  icon: Icons.chevron_right_rounded,
                  onTap: () => _goToPage(index + 1),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _goToPage(int page) {
    if (!_pageController.hasClients) return;
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  /// Back to the first event whenever another date is shown.
  void _resetPager() {
    _pagerIndex = 0;
    if (_pageController.hasClients) _pageController.jumpToPage(0);
  }

  Widget _pagerArrow({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.black.withValues(alpha: 0.28),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(2.w),
          child: Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 22.sp),
        ),
      ),
    );
  }

  Widget _dayEventCard(Object event) {
    if (event is EventModel) {
      return GestureDetector(
        onTap: () => Get.toNamed(AppRoutes.eventDetailsScreen, arguments: event),
        child: EventCardWidget.fromEvent(
          event,
          width: double.infinity,
          borderColor: _colorForEvent(event),
        ),
      );
    }
    final home = event as HomeEventModel;
    // Calendar events open in the same form they were created with (12-31).
    return GestureDetector(
      onTap: () => HomePageAddBottomSheetWidget.addBottomSheet(context,
          event: home, viewOnly: true),
      child: EventCardWidget(
      menu: PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.more_horiz, color: Colors.black54, size: 22),
        onSelected: (v) => HomePageAddBottomSheetWidget.addBottomSheet(context,
            event: home, viewOnly: v == 'view'),
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'view', child: Text('View')),
          PopupMenuItem(value: 'edit', child: Text('Edit')),
        ],
      ),
      title: home.title,
      location: home.location,
      start: home.startsAt,
      end: home.endsAt,
      note: home.note,
      borderColor: _colorForEvent(home),
      width: double.infinity,
    ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      _eventsMap = {};
      for (final event in _eventController.homeEvents) {
        // When a specific family member is selected, only show that person's
        // home events; under "Self" show the logged-in user's own entries.
        // Home events belong to the member picked when creating them
        // (see HomeEventModel.ownerUserId), or to their creator.
        final target =
            _selectedUserId.isEmpty ? _currentUserId() : _selectedUserId;
        if (!_isAll && target.isNotEmpty && event.ownerUserId != target) {
          continue;
        }
        if (event.startsAt != null) {
          // A range event (e.g. 1st to 5th) is on every day of the range.
          final startKey = _dayKey(event.startsAt!);
          var endKey = event.endsAt == null ? startKey : _dayKey(event.endsAt!);
          if (endKey.isBefore(startKey)) endKey = startKey;
          var day = startKey;
          var guard = 0;
          while (!day.isAfter(endKey) && guard < 400) {
            _eventsMap.putIfAbsent(day, () => []).add(event);
            day = day.add(const Duration(days: 1));
            guard++;
          }
        }
      }

      _feedEventsMap = {};
      for (final event in _eventController.calendarEvents) {
        final date = event.schedule?.registrationDate;
        if (date != null) {
          // Same as the card: registration opens -> deadline, a dot on
          // every day of that range.
          final startKey = _dayKey(date);
          final deadline = event.schedule?.deadline;
          var endKey = deadline == null ? startKey : _dayKey(deadline);
          if (endKey.isBefore(startKey)) endKey = startKey;
          var day = startKey;
          var guard = 0;
          while (!day.isAfter(endKey) && guard < 400) {
            _feedEventsMap.putIfAbsent(day, () => []).add(event);
            day = day.add(const Duration(days: 1));
            guard++;
          }
        }
      }

      final selectedEvents =
          _selectedDay == null ? <Object>[] : _getEventsForDay(_selectedDay!);
      final hasEventsOnSelected = selectedEvents.isNotEmpty;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Family-member filter for the calendar (point 1).
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Shrinks (with "…") instead of overflowing on narrow phones.
              Flexible(child: _relationFilter()),
              for (final action in widget.actions) ...[
                SizedBox(width: 8.w),
                action,
              ],
            ],
          ),
          SizedBox(height: 4.h),
          Row(
            children: [
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: _selectedMonthIndex,
                    items: List.generate(
                      12,
                      (i) => DropdownMenuItem<int>(
                        value: i + 1,
                        child: Text(
                          _months[i],
                          style: GoogleFonts.poppins(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF202020),
                          ),
                        ),
                      ),
                    ),
                    onChanged: (month) {
                      if (month != null) {
                        _jumpToMonthYear(month, _selectedYear);
                      }
                    },
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: _years.contains(_selectedYear)
                        ? _selectedYear
                        : _years.first,
                    items: _years
                        .map(
                          (y) => DropdownMenuItem<int>(
                            value: y,
                            child: Text(
                              '$y',
                              style: GoogleFonts.poppins(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF202020),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (year) {
                      if (year != null) {
                        _jumpToMonthYear(_selectedMonthIndex, year);
                      }
                    },
                  ),
                ),
              ),
              IconButton(
                icon: SvgPicture.asset(AppIcons.calendarIcon),
                onPressed: () {
                  setState(() {
                    _calendarFormat = _calendarFormat == CalendarFormat.week
                        ? CalendarFormat.month
                        : CalendarFormat.week;
                  });
                },
              ),
            ],
          ),
          TableCalendar(
            // The first year arrives later from the API. TableCalendar keeps
            // its page number when firstDay changes, which then shows the
            // same month one year earlier (e.g. Jan 2026 under "January
            // 2027"). A new key rebuilds it on the focused month.
            key: ValueKey('cal-$_firstYear'),
            firstDay: DateTime.utc(_firstYear, 1, 1),
            lastDay: DateTime.utc(_lastYear, 12, 31),
            focusedDay: _focusedDay,
            calendarFormat: _calendarFormat,
            startingDayOfWeek: StartingDayOfWeek.monday,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onPageChanged: (focusedDay) {
              setState(() {
                _focusedDay = focusedDay;
                _selectedMonthIndex = focusedDay.month;
                _selectedYear = focusedDay.year;
              });
            },
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                if (!isSameDay(_selectedDay, selectedDay)) _resetPager();
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
                _selectedMonthIndex = focusedDay.month;
                _selectedYear = focusedDay.year;
              });
            },
            headerVisible: false,
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: TextStyle(color: AppColors.colorA4B9DE),
              weekendStyle: TextStyle(color: AppColors.colorA4B9DE),
            ),
            calendarStyle: const CalendarStyle(
              // Disabled — we draw circles in builders
              todayDecoration: BoxDecoration(shape: BoxShape.circle),
              selectedDecoration: BoxDecoration(shape: BoxShape.circle),
              outsideDaysVisible: false,
            ),
            calendarBuilders: CalendarBuilders(
              // The selected date's weekday is highlighted in the header.
              dowBuilder: (context, day) {
                final selected = _selectedDay != null &&
                    day.weekday == _selectedDay!.weekday;
                return Center(
                  child: Text(
                    DateFormat.E().format(day),
                    style: TextStyle(
                      color: selected
                          ? AppColors.primaryColor
                          : AppColors.colorA4B9DE,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                );
              },
              defaultBuilder: (context, day, focusedDay) {
                return _dayCell(
                  day: day,
                  isToday: false,
                  isSelected: false,
                );
              },
              todayBuilder: (context, day, focusedDay) {
                return _dayCell(
                  day: day,
                  isToday: true,
                  isSelected: isSameDay(day, _selectedDay),
                );
              },
              selectedBuilder: (context, day, focusedDay) {
                return _dayCell(
                  day: day,
                  isToday: isSameDay(day, DateTime.now()),
                  isSelected: true,
                );
              },
            ),
          ),
          // The selected date's events, only when it has any.
          if (_selectedDay != null && hasEventsOnSelected)
            _selectedDayPager(selectedEvents),
        ],
      );
    });
  }
}
