import 'package:event_sharing/helpers/app_feedback.dart';
import 'package:event_sharing/helpers/family_member_options.dart' as me;
import 'package:event_sharing/services/api_service.dart';
import 'package:event_sharing/utils/api_constants.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConnectionController extends GetxController {
  final SharedPreferences sharedPreferences;
  final ApiService apiService; 

  ConnectionController(
      {required this.sharedPreferences, required this.apiService});

  // Invitations
  RxList<dynamic> invitations = <dynamic>[].obs;
  RxInt invitationPage = 1.obs;
  RxInt invitationTotal = 0.obs;
  RxBool isLoadingInvitations = false.obs;
  RxBool hasMoreInvitations = true.obs;

  // Connections
  RxList<dynamic> connections = <dynamic>[].obs;
  RxInt connectionPage = 1.obs;
  RxInt connectionTotal = 0.obs;
  RxBool isLoadingConnections = false.obs;
  RxBool hasMoreConnections = true.obs;
  RxString searchQuery = ''.obs;


  // Fetch received connection requests
  Future<void> fetchInvitations({bool isRefresh = true}) async {
    if (isRefresh) {
      invitationPage.value = 1;
      hasMoreInvitations.value = true;
    }

    if (isLoadingInvitations.value || !hasMoreInvitations.value) return;

    try {
      // Only flash a loader when we have nothing cached yet.
      isLoadingInvitations.value = invitations.isEmpty;
      final String url =
          '${ApiConstants.reciveRequestConnections}?page=${invitationPage.value}&limit=10';

      final response = await apiService.get(url);

      if (response['success'] == true) {
        final List<dynamic> data = response['data'];
        final meta = response['meta'];

        if (isRefresh) {
          invitations.assignAll(data);
        } else {
          invitations.addAll(data);
        }
        invitationTotal.value = meta['total'] ?? 0;
        hasMoreInvitations.value = meta['hasNext'] ?? false;

        if (hasMoreInvitations.value) {
          invitationPage.value++;
        }
      }
    } catch (e) {
      AppFeedback.error('Could not load invitations right now.');
    } finally {
      isLoadingInvitations.value = false;
    }
  }

  // Accept connection request
  Future<void> acceptConnection(String requestId, {bool shouldRefresh = true}) async {
    try {
      final String url =
          ApiConstants.acceptRequestConnection.replaceAll('{{id}}', requestId);

      final response = await apiService.patch(url, body: {});

      if (response != null && response['success'] == true) {
        invitations.removeWhere((item) => item['id'] == requestId);
        invitationTotal.value--;
        if (shouldRefresh) {
          fetchConnections(isRefresh: true);
        }
        if (shouldRefresh) {
          AppFeedback.success(response['message']?.toString() ?? 'Connection accepted.');
        }
      }
    } catch (e) {
      AppFeedback.error('Could not accept this connection.');
    }
  }

  // Reject connection request
  Future<void> rejectConnection(String requestId, {bool shouldRefresh = true}) async {
    try {
      final String url =
          ApiConstants.rejectRequestConnection.replaceAll('{{id}}', requestId);

      final response = await apiService.patch(url, body: {});

      if (response != null && response['success'] == true) {
        invitations.removeWhere((item) => item['id'] == requestId);
        invitationTotal.value--;
        if (shouldRefresh) {
          AppFeedback.success(response['message']?.toString() ?? 'Connection ignored.');
        }
      }
    } catch (e) {
      AppFeedback.error('Could not ignore this connection.');
    }
  }

  // Accept all connection requests
  Future<void> acceptAllConnections() async {
    try {
      final List<String> requestIds = invitations
          .map((item) => item['id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toList();

      for (final id in requestIds) {
        await acceptConnection(id, shouldRefresh: false);
      }
      fetchConnections(isRefresh: true);
      fetchInvitations(isRefresh: true);
      AppFeedback.success('All connection requests accepted.');
    } catch (e) {
      AppFeedback.error('Could not accept all connections.');
    }
  }

  // Reject all connection requests
  Future<void> rejectAllConnections() async {
    try {
      final List<String> requestIds = invitations
          .map((item) => item['id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toList();

      for (final id in requestIds) {
        await rejectConnection(id, shouldRefresh: false);
      }
      fetchInvitations(isRefresh: true);
      AppFeedback.success('All connection requests ignored.');
    } catch (e) {
      AppFeedback.error('Could not ignore all connections.');
    }
  }

  // Fetch my connections
  Future<void> fetchConnections({bool isRefresh = true}) async {
    if (isRefresh) {
      connectionPage.value = 1;
      hasMoreConnections.value = true;
    }

    if (isLoadingConnections.value || !hasMoreConnections.value) return;

    try {
      isLoadingConnections.value = connections.isEmpty;
      final String url =
          '${ApiConstants.myConnections}?page=${connectionPage.value}&limit=10';

      final response = await apiService.get(url);

      if (response['success'] == true) {
        final List<dynamic> data = response['data'];
        final meta = response['meta'];

        if (isRefresh) {
          connections.assignAll(_uniquePeers(data));
        } else {
          connections.assignAll(_uniquePeers([...connections, ...data]));
        }
        connectionTotal.value = meta['total'] ?? 0;
        hasMoreConnections.value = meta['hasNext'] ?? false;

        if (hasMoreConnections.value) {
          connectionPage.value++;
        }
      }
    } catch (e) {
      AppFeedback.error('Could not load connections right now.');
    } finally {
      isLoadingConnections.value = false;
    }
  }

  // Remove connection
  Future<void> removeConnection(String connectionId) async {
    try {
      final String url = ApiConstants.removeRequestConnection
          .replaceAll('{{id}}', connectionId);

      final response = await apiService.delete(url);

      if (response['success'] == true) {
        connections.removeWhere((item) => item['id'] == connectionId);
        AppFeedback.success('Connection removed.');
      }
    } catch (e) {
      AppFeedback.error('Could not remove this connection.');
    }
  }

  // Search connections
  /// The other person in a connection row. The signed-in user can be either
  /// the requester or the receiver, so never assume it is the requester.
  Map<String, dynamic> peerOf(dynamic connection) {
    if (connection is! Map) return const {};
    final requester = connection['requester'] is Map
        ? Map<String, dynamic>.from(connection['requester'])
        : <String, dynamic>{};
    final receiver = connection['receiver'] is Map
        ? Map<String, dynamic>.from(connection['receiver'])
        : <String, dynamic>{};
    final myId = me.currentUserId();
    final myIdAsRequester = connection['requesterId']?.toString() ??
        requester['id']?.toString();
    if (myId.isNotEmpty && myIdAsRequester == myId) return receiver;
    if (myId.isNotEmpty) return requester;
    return requester.isNotEmpty ? requester : receiver;
  }

  /// Keep one row per person (a pair can have two accepted rows).
  List<dynamic> _uniquePeers(List<dynamic> rows) {
    final seen = <String>{};
    final result = <dynamic>[];
    for (final row in rows) {
      final id = peerOf(row)['id']?.toString() ?? '';
      if (id.isNotEmpty && !seen.add(id)) continue;
      result.add(row);
    }
    return result;
  }

  List<dynamic> getFilteredConnections() {
    if (searchQuery.value.isEmpty) {
      return connections;
    }
    final query = searchQuery.value.toLowerCase();
    return connections.where((connection) {
      final peer = peerOf(connection);
      final name =
          '${peer['firstName'] ?? ''} ${peer['lastName'] ?? ''}'.toLowerCase();
      final username = (peer['username'] ?? '').toString().toLowerCase();
      final email = (peer['email'] ?? '').toString().toLowerCase();

      return name.contains(query) ||
          username.contains(query) ||
          email.contains(query);
    }).toList();
  }
}
