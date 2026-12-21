import 'package:event_sharing/models/event_model.dart';
import 'package:event_sharing/services/api_service.dart';
import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/api_constants.dart';
import 'package:event_sharing/utils/media_url_utils.dart';
import 'package:event_sharing/views/screen/MyEvent/widgets/event_list_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../base/custom_text.dart';
import 'category_tile.dart';

/// Level of the Categories drill-down: Category → Sub category → Program.
enum CategoryLevel { category, subcategory, program }

/// One step of the Categories drill-down.
///
/// A category shows its sub categories, a sub category its programs, as the
/// same square pictures as the Categories screen. Tapping one opens the next
/// level. When a level has nothing under it (a program, or a category without
/// sub categories) the screen shows that level's events instead.
class CategoriesSearchAppliedScreen extends StatefulWidget {
  final dynamic category;
  final CategoryLevel level;

  const CategoriesSearchAppliedScreen({
    super.key,
    required this.category,
    this.level = CategoryLevel.category,
  });

  @override
  State<CategoriesSearchAppliedScreen> createState() =>
      _CategoriesSearchAppliedScreenState();
}

class _CategoriesSearchAppliedScreenState
    extends State<CategoriesSearchAppliedScreen> {
  /// Items one level down, as returned by the API.
  List<Map<String, dynamic>> _children = [];

  /// Level of the items in [_children].
  CategoryLevel _childLevel = CategoryLevel.subcategory;

  List<EventModel> _events = [];
  bool _showEvents = false;
  bool _isLoading = true;
  String? _error;

  int _page = 1;
  final int _limit = 10;
  bool _hasMore = false;
  bool _isLoadingMore = false;
  final ScrollController _scrollController = ScrollController();

  Map<String, dynamic> get _node => _asMap(widget.category) ?? const {};
  String get _id => _node['id']?.toString() ?? '';
  String get _title => _node['name']?.toString() ?? 'Category';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return null;
  }

  List<Map<String, dynamic>> _listFrom(dynamic raw) {
    List<dynamic> list = const [];
    if (raw is List) {
      list = raw;
    } else if (raw is Map && raw['data'] is List) {
      list = raw['data'] as List;
    }
    return list.map(_asMap).whereType<Map<String, dynamic>>().toList();
  }

  Future<List<Map<String, dynamic>>> _fetchList(String url) async {
    final response = await Get.find<ApiService>().get(url);
    if (response is Map && response['success'] == true) {
      return _listFrom(response['data']);
    }
    return const [];
  }

  /// Loads the next level; falls back to this level's events when empty.
  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      if (_id.isEmpty) throw Exception('Category ID is missing');

      var children = <Map<String, dynamic>>[];
      var childLevel = CategoryLevel.program;
      switch (widget.level) {
        case CategoryLevel.category:
          children = await _fetchList(
              '${ApiConstants.subCategoriesEvent(_id)}&limit=100');
          childLevel = CategoryLevel.subcategory;
          if (children.isEmpty) {
            // Programs placed straight under the category.
            children = (await _fetchList(
                    '${ApiConstants.getProgrambyCategory(_id)}&limit=100'))
                .where((p) => (p['subcategoryId']?.toString() ?? '').isEmpty)
                .toList();
            childLevel = CategoryLevel.program;
          }
          break;
        case CategoryLevel.subcategory:
          children = await _fetchList(
              '${ApiConstants.getProgrambySubCategory(_id)}&limit=100');
          childLevel = CategoryLevel.program;
          break;
        case CategoryLevel.program:
          break;
      }

      if (!mounted) return;
      if (children.isNotEmpty) {
        setState(() {
          _children = children;
          _childLevel = childLevel;
          _showEvents = false;
          _isLoading = false;
        });
        return;
      }
      setState(() => _showEvents = true);
      await _fetchEvents(reset: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _eventsUrl(int page) {
    switch (widget.level) {
      case CategoryLevel.category:
        return '${ApiConstants.categorieDetailsEvent(_id)}?page=$page&limit=$_limit';
      case CategoryLevel.subcategory:
        return '${ApiConstants.createEvent}?subcategoryId=$_id&page=$page&limit=$_limit';
      case CategoryLevel.program:
        return '${ApiConstants.createEvent}?programId=$_id&page=$page&limit=$_limit';
    }
  }

  List<EventModel> _parseEvents(dynamic response) {
    if (response is! Map) return [];
    dynamic data = response['data'];
    // Category details: data.events.data
    final asMap = _asMap(data);
    if (asMap != null && asMap['events'] != null) data = asMap['events'];
    return _listFrom(data).map(EventModel.fromJson).toList();
  }

  bool _parseHasNext(dynamic response) {
    if (response is! Map) return false;
    final data = _asMap(response['data']);
    final metas = [
      _asMap(data?['events'])?['meta'],
      response['meta'],
      data?['meta'],
    ];
    return metas.any((m) => m is Map && m['hasNext'] == true);
  }

  Future<void> _fetchEvents({required bool reset}) async {
    if (reset) {
      _page = 1;
      _events = [];
    }
    final response = await Get.find<ApiService>().get(_eventsUrl(_page));
    if (!mounted) return;
    if (response is Map && response['success'] == true) {
      setState(() {
        _events = [..._events, ..._parseEvents(response)];
        _hasMore = _parseHasNext(response);
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = (response is Map ? response['message']?.toString() : null) ??
            'Failed to fetch events';
        _isLoading = false;
      });
    }
  }

  void _onScroll() {
    if (!_showEvents || !_hasMore || _isLoadingMore) return;
    if (_scrollController.position.extentAfter < 200) _loadMore();
  }

  Future<void> _loadMore() async {
    setState(() {
      _isLoadingMore = true;
      _page++;
    });
    try {
      await _fetchEvents(reset: false);
    } catch (_) {
      _page--;
    }
    if (mounted) setState(() => _isLoadingMore = false);
  }

  void _open(Map<String, dynamic> child) {
    Get.to(
      () => CategoriesSearchAppliedScreen(category: child, level: _childLevel),
      transition: Transition.rightToLeft,
      preventDuplicates: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: CustomText(
          text: _title,
          fontsize: 18.sp,
          fontWeight: FontWeight.w500,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: Colors.black, size: 18.w),
          onPressed: () => Get.back(),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: RefreshIndicator(onRefresh: _load, child: _body()),
      ),
    );
  }

  Widget _message(String text, {Color? color}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: 120.h),
        Center(
          child: Text(text,
              textAlign: TextAlign.center, style: TextStyle(color: color)),
        ),
      ],
    );
  }

  Widget _body() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _message(_error!, color: Colors.red);

    if (!_showEvents) {
      // Same grid and picture size as the Categories screen.
      return GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(top: 8.h, bottom: 16.h),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 1.0,
          crossAxisSpacing: 8.0.w,
          mainAxisSpacing: 8.0.h,
        ),
        itemCount: _children.length,
        itemBuilder: (context, index) {
          final child = _children[index];
          return CategoryTile(
            name: child['name']?.toString() ?? 'Unknown',
            imageUrl: MediaUrlUtils.resolve(child['imageUrl']) ??
                MediaUrlUtils.fromMap(child),
            onTap: () => _open(child),
          );
        },
      );
    }

    if (_events.isEmpty) return _message('No events found');

    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(bottom: 16.h),
      itemCount: _events.length + 1 + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
            child: CustomText(
              text: 'Total ${_events.length}${_hasMore ? '+' : ''} Events',
              fontsize: 20.sp,
              color: AppColors.blackColor,
              fontWeight: FontWeight.w500,
              textAlign: TextAlign.left,
            ),
          );
        }
        if (index > _events.length) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h),
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        return EventListCard(event: _events[index - 1]);
      },
    );
  }
}
