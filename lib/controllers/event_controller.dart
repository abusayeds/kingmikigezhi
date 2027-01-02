import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/event_model.dart';
import '../models/home_event_model.dart';
import '../services/api_service.dart';
import '../utils/api_constants.dart';

class EventController extends GetxController {
  final ApiService apiService;
  final SharedPreferences sharedPreferences;

  EventController({required this.apiService, required this.sharedPreferences});

  final RxList<EventModel> upcomingEvents = <EventModel>[].obs;
  final RxBool isLoadingUpcoming = false.obs;
  final RxInt upcomingPage = 1.obs;
  final RxBool upcomingHasNext = false.obs;
  final RxInt totalUpcomingEvents = 0.obs;

  final RxList<HomeEventModel> homeEvents = <HomeEventModel>[].obs;
  final RxBool isLoadingHomeEvents = false.obs;

  final RxList<EventModel> calendarEvents = <EventModel>[].obs;

  final Rx<EventModel?> eventDetails = Rx<EventModel?>(null);
  final RxBool isLoadingDetails = false.obs;

  final RxString searchUpcomingQuery = "".obs;

  @override
  void onInit() {
    super.onInit();
  }

  Future<void> fetchUpcomingEvents({
    bool isLoadMore = false,
    bool force = false,
    String? search,
  }) async {
    if (isLoadMore) {
      if (!upcomingHasNext.value) return;
      upcomingPage.value++;
    } else {
      upcomingPage.value = 1;
      // Only show full-page loader when we have nothing to display yet.
      if (force || upcomingEvents.isEmpty) {
        isLoadingUpcoming.value = upcomingEvents.isEmpty;
      }
      if (search != null) {
        searchUpcomingQuery.value = search.trim();
      }
    }

    try {
      String url = "${ApiConstants.getUpcomingEvents}?page=${upcomingPage.value}&limit=10";
      if (searchUpcomingQuery.value.isNotEmpty) {
        url += "&searchTerm=${Uri.encodeQueryComponent(searchUpcomingQuery.value)}";
      }

      final response = await apiService.get(url);
      if (response['success'] == true) {
        final List<dynamic> data = response['data'];
        final List<EventModel> newEvents = data.map((json) => EventModel.fromJson(json)).toList();

        if (isLoadMore) {
          upcomingEvents.addAll(newEvents);
        } else {
          upcomingEvents.value = newEvents;
        }

        upcomingHasNext.value = response['meta']['hasNext'] ?? false;
        totalUpcomingEvents.value = response['meta']['total'] ?? 0;
      }
    } catch (e) {
      debugPrint("Error fetching upcoming events: $e");
    } finally {
      isLoadingUpcoming.value = false;
    }
  }

  Future<void> fetchEventDetails(String eventId) async {
    final hasCached =
        eventDetails.value != null && eventDetails.value?.id == eventId;
    if (!hasCached) {
      isLoadingDetails.value = true;
    }
    try {
      final url = ApiConstants.getEventsDetails.replaceAll(':eventId', eventId);
      final response = await apiService.get(url);
      if (response['success'] == true) {
        eventDetails.value = EventModel.fromJson(response['data']);
      }
    } catch (e) {
      debugPrint("Error fetching event details: $e");
    } finally {
      isLoadingDetails.value = false;
    }
  }

  Future<void> fetchHomeEvents() async {
    if (homeEvents.isEmpty) {
      isLoadingHomeEvents.value = true;
    }
    try {
      final response = await apiService.get(ApiConstants.getHomeEvents);
      if (response['success'] == true) {
        final List<dynamic> data = response['data'];
        homeEvents.value = data.map((json) => HomeEventModel.fromJson(json)).toList();
      }
    } catch (e) {
      debugPrint("Error fetching home events: $e");
    } finally {
      isLoadingHomeEvents.value = false;
    }
  }

  /// Family member whose events the calendar currently shows.
  /// Empty string means "Self" (the logged-in user).
  final RxString calendarMemberId = ''.obs;

  /// [calendarMemberId] value meaning "All": Self + every family member.
  static const String allMembersId = '*';

  /// With "All": who each calendar event belongs to
  /// (event id -> userIds, '' = Self), so the calendar can colour it.
  final RxMap<String, List<String>> calendarEventOwners =
      <String, List<String>>{}.obs;

  List<String> _allMemberIds = const [];

  String _calendarFeedUrl(String memberId) => memberId.isEmpty
      ? '${ApiConstants.familyEventsByRelation('Self')}&page=1&limit=100'
      : '${ApiConstants.familyEventsByMember(memberId)}&page=1&limit=100';

  /// "All": the events of Self and of every family member in [memberIds],
  /// each tagged with its owner(s) in [calendarEventOwners].
  Future<void> fetchCalendarEventsForAll(List<String> memberIds) async {
    _allMemberIds = List<String>.from(memberIds);
    final wasAll = calendarMemberId.value == allMembersId;
    calendarMemberId.value = allMembersId;
    // Coming from one person: drop their list now, so it is not shown in
    // the wrong colours while everyone's events load.
    if (!wasAll) {
      calendarEventOwners.clear();
      calendarEvents.clear();
    }
    isLoadingCalendar.value = calendarEvents.isEmpty;
    try {
      final ids = <String>['', ...memberIds.where((id) => id.trim().isNotEmpty).toSet()];
      final results = await Future.wait(ids.map((id) async {
        try {
          final response = await apiService.get(_calendarFeedUrl(id));
          if (response['success'] == true) {
            final List<dynamic> data = response['data'] ?? [];
            return (owner: id, events: data.map((j) => EventModel.fromJson(j)).toList());
          }
        } catch (_) {}
        return (owner: id, events: <EventModel>[]);
      }));
      // The user picked one person while this was loading.
      if (calendarMemberId.value != allMembersId) return;

      final list = <EventModel>[];
      final owners = <String, List<String>>{};
      for (final r in results) {
        for (final e in r.events) {
          final key = (e.id == null || e.id!.isEmpty) ? 'idx${list.length}' : e.id!;
          if (!owners.containsKey(key)) {
            owners[key] = [];
            list.add(e);
          }
          if (!owners[key]!.contains(r.owner)) owners[key]!.add(r.owner);
        }
      }
      calendarEventOwners.assignAll(owners);
      calendarEvents.value = list;
    } catch (e) {
      debugPrint("Error fetching calendar events (all): $e");
    } finally {
      isLoadingCalendar.value = false;
    }
  }
  final RxBool isLoadingCalendar = false.obs;

  /// Events for the calendar.
  ///
  /// With [userId] the calendar shows that specific family member's events.
  /// This is keyed on the person (not their relationship), so it stays correct
  /// when the viewer belongs to several families and a relationship such as
  /// "Spouse" maps to more than one person. An empty [userId] means "Self" and
  /// loads the logged-in user's own events.
  Future<void> fetchCalendarEvents({String? userId}) async {
    final memberId = (userId ?? calendarMemberId.value).trim();
    // A plain refresh while "All" is shown keeps showing everyone.
    if (memberId == allMembersId) {
      return fetchCalendarEventsForAll(_allMemberIds);
    }
    // Another person: drop the previous list so it is not shown in the new
    // person's colour while theirs loads.
    if (calendarMemberId.value != memberId) calendarEvents.clear();
    calendarMemberId.value = memberId;
    calendarEventOwners.clear();

    isLoadingCalendar.value = calendarEvents.isEmpty;
    try {
      final List<EventModel> allEvents = [];

      // Self -> own events via the relationship feed (never ambiguous).
      // A specific member -> that person's events via the by-member feed.
      final url = _calendarFeedUrl(memberId);

      final response = await apiService.get(url);
      // The user picked someone else while this was loading: drop the stale
      // result so it cannot overwrite the newer person's events.
      if (calendarMemberId.value != memberId) return;
      if (response['success'] == true) {
        final List<dynamic> data = response['data'] ?? [];
        allEvents.addAll(data.map((json) => EventModel.fromJson(json)));
      }

      // One entry per event id.
      final seen = <String>{};
      calendarEvents.value = allEvents.where((e) {
        final id = e.id;
        if (id == null || id.isEmpty) return true;
        return seen.add(id);
      }).toList();
    } catch (e) {
      debugPrint("Error fetching calendar events: $e");
    } finally {
      isLoadingCalendar.value = false;
    }
  }

  Future<bool> createHomeEvent(Map<String, dynamic> requestBody) async {
    try {
      final response = await apiService.post(
        ApiConstants.createHomeEvent,
        body: requestBody,
      );

      if (response != null && response['success'] == true) {
        Fluttertoast.showToast(
          msg: response['message'] ?? "Home event created successfully!",
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.BOTTOM,
        );
        return true;
      }
      return false;
    } catch (e) {
      Fluttertoast.showToast(
        msg: "Failed to create event: $e",
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
      return false;
    }
  }

  /// Update a calendar (home) event. Only its creator may do this.
  Future<bool> updateHomeEvent(String id, Map<String, dynamic> body) async {
    try {
      final response = await apiService.patch(
        ApiConstants.homeEventById.replaceAll(':id', id),
        body: body,
      );
      if (response != null && response['success'] == true) return true;
      Fluttertoast.showToast(
        msg: response?['message']?.toString() ?? 'Could not update the event',
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
      return false;
    } catch (e) {
      Fluttertoast.showToast(msg: 'Could not update the event: $e');
      return false;
    }
  }

  /// Delete a calendar (home) event. Only its creator may do this.
  Future<bool> deleteHomeEvent(String id) async {
    try {
      final response = await apiService
          .delete(ApiConstants.homeEventById.replaceAll(':id', id));
      if (response != null && response['success'] == true) {
        homeEvents.removeWhere((e) => e.id == id);
        return true;
      }
      Fluttertoast.showToast(
        msg: response?['message']?.toString() ?? 'Could not delete the event',
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
      return false;
    } catch (e) {
      Fluttertoast.showToast(msg: 'Could not delete the event: $e');
      return false;
    }
  }

  Future<bool> createEvent(Map<String, dynamic> requestBody) async {
    try {
      isLoadingDetails.value = true;
      update();

      final response = await apiService.post(
        ApiConstants.createEvent,
        body: requestBody,
      );

      isLoadingDetails.value = false;
      update();

      if (response != null && response['success'] == true) {
        Fluttertoast.showToast(
          msg: response['message'] ?? "Event created successfully!",
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.BOTTOM,
        );
        return true;
      }
      return false;
    } catch (e) {
      isLoadingDetails.value = false;
      update();
      Fluttertoast.showToast(
        msg: "Failed to create event: $e",
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
      return false;
    }
  }
}
