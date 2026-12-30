import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/app_icons.dart';
import 'package:event_sharing/utils/style.dart';
import 'package:event_sharing/views/base/custom_button.dart';
import 'package:event_sharing/views/base/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:get/get.dart';
import '../../../../controllers/event_controller.dart';
import '../../../../controllers/family_controller.dart';
import '../../../../helpers/family_member_options.dart';


class HomePageAddBottomSheetWidget extends StatefulWidget {
  const HomePageAddBottomSheetWidget({super.key});

  @override
  State<HomePageAddBottomSheetWidget> createState() => _HomePageAddBottomSheetWidgetState();
  /// HomePage AddBottomSheet
  static addBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (BuildContext context) {
        return const HomePageAddBottomSheetWidget();
      },
    );
  }
}

class _HomePageAddBottomSheetWidgetState extends State<HomePageAddBottomSheetWidget> {
  final TextEditingController _typeCTRL = TextEditingController();
  final TextEditingController _locationCTRL = TextEditingController();
  final TextEditingController _urlCTRL = TextEditingController();
  final TextEditingController _noteCTRL = TextEditingController();
  final TextEditingController _startsDateCTRL = TextEditingController();
  final TextEditingController _startsTimeCTRL = TextEditingController();
  final TextEditingController _endsDateCTRL = TextEditingController();
  final TextEditingController _endsTimeCTRL = TextEditingController();

  /// userId of the family member this event is for; '' = Self.
  String _selectedMemberId = '';
  List<FamilyMemberOption> _memberOptions = familyMemberOptions(const []);
  String? _selectedRepeat;
  // Must match the backend HomeEventRepeat enum.
  final List<String> _repeat = ['Never', 'Daily', 'Weekly', 'Monthly', 'Yearly'];

  final EventController _eventController = Get.find<EventController>();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  /// Same people as the calendar filter: Self + every family member.
  Future<void> _loadMembers() async {
    final family = Get.find<FamilyController>();
    if (family.cachedAllMyFamilyMembers.isNotEmpty) {
      _memberOptions = familyMemberOptions(family.cachedAllMyFamilyMembers);
    }
    try {
      final members = await family.fetchAllMyFamilyMembers();
      if (!mounted) return;
      // A failed refresh returns nothing; keep the list already shown.
      if (members.isEmpty && _memberOptions.length > 1) return;
      setState(() => _memberOptions = familyMemberOptions(members));
    } catch (_) {
      // Keep just "Self".
    }
  }
  @override
  Widget build(BuildContext context) {
    double sheetHeight = MediaQuery
        .of(context)
        .size
        .height * 0.9;

    return SizedBox(
      height: sheetHeight,
      child: SingleChildScrollView(
        child: Container(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
            color: AppColors.backgroundColor,
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type Section
              _label('Title', required: true),
              CustomTextField(
                controller: _typeCTRL,
                hintText: 'Type Title',
                fillHeight: true,
              ),
              SizedBox(height: 8.h),
              // Location
              _label('Location'),
              CustomTextField(
                controller: _locationCTRL,
                hintText: 'Type Location',
                fillHeight: true,
              ),
              SizedBox(height: 8.h),
              // Member
              _label('Member', required: true),
              Container(
                height: AppStyles.standardHeight,
                alignment: Alignment.center,
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                decoration: BoxDecoration(
                  color: AppColors.fillColor,
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: AppColors.primaryColor, width: 1),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedMemberId,
                    dropdownColor: AppColors.fillColor,
                    menuWidth: 240.w,
                    borderRadius: BorderRadius.circular(8.r),
                    hint: Text("Select Member", style: TextStyle(color: AppColors.hintColor, fontFamily: 'Poppins', fontSize: 13.sp)),
                    icon: SvgPicture.asset(AppIcons.downArrowIcon, width: 16.w, color: AppColors.primaryColor,
                    ),
                    isExpanded: true,
                    items: _memberOptions.asMap().entries.map((entry) {
                      final option = entry.value;
                      return DropdownMenuItem<String>(
                        value: option.userId,
                        child: Row(
                          children: [
                            familyMemberDot(familyMemberColor(entry.key), size: 10.w),
                            SizedBox(width: 8.w),
                            Flexible(
                              child: Text(
                                option.label,
                                overflow: TextOverflow.ellipsis,
                                style:   TextStyle(color: Colors.black,fontSize: 13.sp),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      setState(() {
                        _selectedMemberId = newValue ?? '';
                      });
                    },
                  ),
                ),
              ),
              SizedBox(height: 8.h),
              // Status
              // Starts
              _label('Starts', required: true),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: CustomTextField(
                      prifixicon: IconButton(
                          onPressed: () => _selectDate(context, _startsDateCTRL),
                          icon: const Icon(Icons.calendar_today_rounded)),
                      controller: _startsDateCTRL,
                      hintText: 'Date',
                      readOnly: true,
                      fillHeight: true,
                      validator: (_) => null,
                      onTab: () => _selectDate(context, _startsDateCTRL),
                      contenpaddingHorizontal: 4.w,
                    ),
                  ),
                  SizedBox(width: 15.w),
                  Expanded(
                    child: CustomTextField(
                      prifixicon: IconButton(
                          onPressed: () => _selectTime(context, _startsTimeCTRL),
                          icon: const Icon(Icons.watch_later_rounded)),
                      controller: _startsTimeCTRL,
                      hintText: 'Time',
                      readOnly: true,
                      fillHeight: true,
                      validator: (_) => null,
                      onTab: () => _selectTime(context, _startsTimeCTRL),
                      contenpaddingHorizontal: 4.w,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              // ends
              // Ends
              _label('Ends', required: true),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: CustomTextField(
                      prifixicon: IconButton(
                          onPressed: () => _selectDate(context, _endsDateCTRL),
                          icon: const Icon(Icons.calendar_today_rounded)),
                      controller: _endsDateCTRL,
                      hintText: 'Date',
                      readOnly: true,
                      fillHeight: true,
                      validator: (_) => null,
                      onTab: () => _selectDate(context, _endsDateCTRL),
                      contenpaddingHorizontal: 4.w,
                    ),
                  ),
                  SizedBox(width: 15.w),
                  Expanded(
                    child: CustomTextField(
                      prifixicon: IconButton(
                          onPressed: () => _selectTime(context, _endsTimeCTRL),
                          icon: const Icon(Icons.watch_later_rounded)),
                      controller: _endsTimeCTRL,
                      hintText: 'Time',
                      readOnly: true,
                      fillHeight: true,
                      validator: (_) => null,
                      onTab: () => _selectTime(context, _endsTimeCTRL),
                      contenpaddingHorizontal: 4.w,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              // Repeat Function
              _label('Repeat Function'),
              Container(
                height: AppStyles.standardHeight,
                alignment: Alignment.center,
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                decoration: BoxDecoration(
                  color: AppColors.fillColor,
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: AppColors.primaryColor, width: 1),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedRepeat,
                    dropdownColor: AppColors.fillColor,
                    menuWidth: 240.w,
                    borderRadius: BorderRadius.circular(8.r),
                    hint: Text("Select Repeat", style: TextStyle(color: AppColors.hintColor, fontFamily: 'Poppins', fontSize: 13.sp)),
                    icon: SvgPicture.asset(AppIcons.downArrowIcon, width: 16.w, color: AppColors.primaryColor,),
                    isExpanded: true,
                    items: _repeat.map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(
                          value,
                          style:   TextStyle(color: Colors.black,fontSize: 13.sp),

                        ),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      setState(() {
                        _selectedRepeat = newValue;
                      });
                    },
                  ),
                ),
              ),
              SizedBox(height: 8.h),
              //Url
              _label('URL'),
              CustomTextField(
                controller: _urlCTRL,
                hintText: 'Type URL',
                fillHeight: true,
              ),
              SizedBox(height: 8.h),
              // Note
              _label('Note'),
              CustomTextField(
                controller: _noteCTRL,
                maxLines: 2,
                hintText: 'Type Note',
              ),
              SizedBox(height: 24.h),
              // Row for buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: CustomButton(
                      borderColor: AppColors.buttonColor,
                      onTap: () => Navigator.pop(context),
                      text: "Cancel",
                      color: AppColors.colorEDF2F4,
                      textColor: Colors.black,
                    ),
                  ),
                  SizedBox(width: 16.w),
                  Expanded(
                    child: CustomButton(
                      loading: _isLoading,
                      onTap: () {
                        if (!_isLoading) _createEvent();
                      },
                      text: "Add",
                      textColor: Colors.white,
                      color: AppColors.buttonColor,
                    ),
                  ),
                ],
              ),

            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createEvent() async {
    String? error;
    if (_typeCTRL.text.trim().isEmpty) {
      error = "Please enter event title";
    } else if (_startsDateCTRL.text.isEmpty || _startsTimeCTRL.text.isEmpty) {
      error = "Please select start date and time";
    } else if (_endsDateCTRL.text.isEmpty || _endsTimeCTRL.text.isEmpty) {
      error = "Please select end date and time";
    } else {
      final start = _combineDateAndTime(_startsDateCTRL.text, _startsTimeCTRL.text);
      final end = _combineDateAndTime(_endsDateCTRL.text, _endsTimeCTRL.text);
      if (start != null && end != null &&
          !DateTime.parse(end).isAfter(DateTime.parse(start))) {
        error = "End time must be after start time";
      }
    }
    if (error != null) {
      Fluttertoast.showToast(
        msg: error,
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      String? startDateTimeStr;
      if (_startsDateCTRL.text.isNotEmpty && _startsTimeCTRL.text.isNotEmpty) {
        startDateTimeStr = _combineDateAndTime(_startsDateCTRL.text, _startsTimeCTRL.text);
      }

      String? endDateTimeStr;
      if (_endsDateCTRL.text.isNotEmpty && _endsTimeCTRL.text.isNotEmpty) {
        endDateTimeStr = _combineDateAndTime(_endsDateCTRL.text, _endsTimeCTRL.text);
      }

      final Map<String, dynamic> requestBody = {
        "title": _typeCTRL.text.trim(),
        "location": _locationCTRL.text.trim(),
        // userId of the chosen family member, or the creator's own id
        // for "Self", so the calendar shows it under that person.
        "member": _selectedMemberId.isNotEmpty
            ? _selectedMemberId
            : (currentUserId().isNotEmpty ? currentUserId() : "Self"),
        "startsAt": startDateTimeStr,
        "endsAt": endDateTimeStr,
        "repeatFunction": _selectedRepeat ?? "Never",
        "url": _normalizeUrl(_urlCTRL.text),
        "note": _noteCTRL.text.trim(),
      };

      final success = await _eventController.createHomeEvent(requestBody);

      setState(() {
        _isLoading = false;
      });

      if (success) {
        _eventController.fetchHomeEvents();
        Fluttertoast.showToast(
          msg: "Event created successfully",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
        );
        if (mounted) {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      Fluttertoast.showToast(
        msg: "Failed to create event: $e",
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
    }
  }

  /// URL is optional; "example.com" is sent as "https://example.com"
  /// because the server only accepts full URLs.
  String _normalizeUrl(String raw) {
    final url = raw.trim();
    if (url.isEmpty) return '';
    final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(url);
    return hasScheme ? url : 'https://$url';
  }

  /// Field label; required ones end with a red *.
  Widget _label(String text, {bool required = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Text.rich(
        TextSpan(
          text: text,
          style: GoogleFonts.poppins(
              fontSize: 16.sp, fontWeight: FontWeight.w500, color: Colors.black),
          children: [
            if (required)
              const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
          ],
        ),
      ),
    );
  }

  String? _combineDateAndTime(String dateStr, String timeStr) {
    try {
      final date = DateFormat('yyyy-MM-dd').parse(dateStr);
      final time = DateFormat('hh:mm a').parse(timeStr);
      final combined = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      return combined.toUtc().toIso8601String();
    } catch (e) {
      return null;
    }
  }
}

Future<void> _selectDate(BuildContext context, TextEditingController controller) async {
  final DateTime? picked = await showDatePicker(
    context: context,
    initialDate: DateTime.now(),
    firstDate: DateTime(2023),
    lastDate: DateTime(2101),
    builder: (context, child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColors.buttonColor, // header & OK/Cancel button color
            onPrimary: Colors.white, // text color on header
            onSurface: Colors.black, // body text color
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.buttonColor, // button text color
            ),
          ),
        ),
        child: child!,
      );
    },
  );
  if (picked != null) {
    controller.text = DateFormat('yyyy-MM-dd').format(picked);
  }
}


Future<void> _selectTime(BuildContext context, TextEditingController controller) async {
  final TimeOfDay? picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.now(),
    builder: (context, child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColors.buttonColor,
            onPrimary: Colors.white,
            onSurface: Colors.black,
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.buttonColor,
            ),
          ),
        ),
        child: child!,
      );
    },
  );
  if (picked != null) {
    final now = DateTime.now();
    final dateTime = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
    controller.text = DateFormat('hh:mm a').format(dateTime);
  }
}
