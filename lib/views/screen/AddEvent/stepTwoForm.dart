import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/app_icons.dart';
import 'package:event_sharing/utils/style.dart';
import 'package:event_sharing/views/base/custom_button.dart';
import 'package:event_sharing/views/base/custom_text_field.dart';
import 'package:event_sharing/views/screen/AddEvent/controller/addEventController.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class StepTwoForm extends StatefulWidget {
  const StepTwoForm({super.key});

  @override
  State<StepTwoForm> createState() => _StepTwoFormState();
}

class _StepTwoFormState extends State<StepTwoForm> {
  final TextEditingController costCRTL = TextEditingController();
  final TextEditingController finalDateCRTL = TextEditingController();
  final TextEditingController finalTimeCRTL = TextEditingController();
  final TextEditingController lateFeeCRTL = TextEditingController();
  
  final Addeventcontroller addEventController = Get.find<Addeventcontroller>();
  
  final TextEditingController _startsDateCTRL = TextEditingController();
  final TextEditingController _startsTimeCTRL = TextEditingController();
  final TextEditingController _endsDateCTRL = TextEditingController();
  final TextEditingController _endsTimeCTRL = TextEditingController();

  String? _selectedCompetitionLevel;
  String? _selectedType;
  String? _selectedCostOption;
  final List<String> competitionLevel =
      Addeventcontroller.allowedCompetitionLevels;
  final List<String> type = ['Onsite', 'Online', 'Hybrid'];
  final List<String> costOptions = ['Has Final Deadline', 'No Final Deadline'];

  @override
  void initState() {
    super.initState();
    addEventController.registerStepSaver(_saveDataToController);
    // Initialize with existing data if any.
    // Guard dropdown values: if the API value isn't in the list, keep it null
    // to avoid DropdownButton assertion errors (e.g. "Preliminary").
    _selectedCompetitionLevel =
        competitionLevel.contains(addEventController.competitionLevel)
            ? addEventController.competitionLevel
            : null;
    // Drop legacy/invalid values so update does not resubmit them.
    if (_selectedCompetitionLevel == null) {
      addEventController.competitionLevel = null;
    }
    _selectedType =
        type.contains(addEventController.eventType) ? addEventController.eventType : null;
    _startsDateCTRL.text = addEventController.registrationDate ?? "";
    _startsTimeCTRL.text = addEventController.registrationTime ?? "";
    _endsDateCTRL.text = addEventController.deadlineDate ?? "";
    _endsTimeCTRL.text = addEventController.deadlineTime ?? "";
    costCRTL.text = _formatNumber(addEventController.cost);
    finalDateCRTL.text = addEventController.finalDeadlineDate ?? "";
    finalTimeCRTL.text = addEventController.finalDeadlineTime ?? "";
    lateFeeCRTL.text = _formatNumber(addEventController.lateFee);
    _selectedCostOption = addEventController.hasFinalDeadline ? 'Has Final Deadline' : 'No Final Deadline';
  }

  // Show 500 instead of 500.0
  String _formatNumber(double? value) {
    if (value == null) return "";
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  @override
  void dispose() {
    addEventController.unregisterStepSaver(_saveDataToController);
    super.dispose();
  }

  /// Field title with a red * for fields that must be filled in.
  Widget _requiredLabel(String text) {
    return Text.rich(
      TextSpan(
        text: text,
        style: AppStyles.formLabel(),
        children: const [
          TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
        ],
      ),
    );
  }

  void _saveDataToController() {
    // Keep the original value (e.g. from the API in edit mode) if the user
    // didn't pick a new one from the dropdown.
    if (_selectedCompetitionLevel != null) {
      addEventController.competitionLevel = _selectedCompetitionLevel;
    }
    if (_selectedType != null) {
      addEventController.eventType = _selectedType;
    }
    addEventController.registrationDate = _startsDateCTRL.text;
    addEventController.registrationTime = _startsTimeCTRL.text;
    addEventController.deadlineDate = _endsDateCTRL.text;
    addEventController.deadlineTime = _endsTimeCTRL.text;
    addEventController.cost = double.tryParse(costCRTL.text);
    addEventController.hasFinalDeadline = _selectedCostOption == 'Has Final Deadline';
    addEventController.finalDeadlineDate = finalDateCRTL.text;
    addEventController.finalDeadlineTime = finalTimeCRTL.text;
    addEventController.lateFee = double.tryParse(lateFeeCRTL.text);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24.w, 4.h, 24.w, 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: Text('Step 2: Details',
                style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600)),
          ),
          _requiredLabel('Competition Level'),
          SizedBox(height: 6.h),
          _buildDropdown(
            value: _selectedCompetitionLevel,
            hint: "Select Competition Level",
            items: competitionLevel,
            onChanged: (v) => setState(() => _selectedCompetitionLevel = v),
          ),
          SizedBox(height: 10.h),
          _requiredLabel('Type'),
          SizedBox(height: 6.h),
          _buildDropdown(
            value: _selectedType,
            hint: "Select Type",
            items: type,
            onChanged: (v) => setState(() => _selectedType = v),
          ),
          SizedBox(height: 10.h),
          _requiredLabel('Registration Open'),
          SizedBox(height: 6.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: CustomTextField(
                  prifixicon: IconButton(
                    onPressed: () => _selectDate(context, _startsDateCTRL),
                    icon: Icon(Icons.calendar_today_rounded, color: AppColors.primaryColor, size: 20.w),
                  ),
                  controller: _startsDateCTRL,
                  hintText: 'Date',
                  readOnly: true,
                  fillHeight: true,
                ),
              ),
              SizedBox(width: 15.w),
              Expanded(
                child: CustomTextField(
                  prifixicon: IconButton(
                    onPressed: () => _selectTime(context, _startsTimeCTRL),
                    icon: Icon(Icons.watch_later_rounded, color: AppColors.primaryColor, size: 20.w),
                  ),
                  controller: _startsTimeCTRL,
                  hintText: 'Time',
                  readOnly: true,
                  fillHeight: true,
                ),
              ),
            ],
          ),

          SizedBox(height: 10.h),
          _requiredLabel('Deadline'),
          SizedBox(height: 6.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: CustomTextField(
                  prifixicon: IconButton(
                    onPressed: () => _selectDate(context, _endsDateCTRL),
                    icon: Icon(Icons.calendar_today_rounded, color: AppColors.primaryColor, size: 20.w),
                  ),
                  controller: _endsDateCTRL,
                  hintText: 'Date',
                  readOnly: true,
                  fillHeight: true,
                ),
              ),
              SizedBox(width: 15.w),
              Expanded(
                child: CustomTextField(
                  prifixicon: IconButton(
                    onPressed: () => _selectTime(context, _endsTimeCTRL),
                    icon: Icon(Icons.watch_later_rounded, color: AppColors.primaryColor, size: 20.w),
                  ),
                  controller: _endsTimeCTRL,
                  hintText: 'Time',
                  readOnly: true,
                  fillHeight: true,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Text('Cost', style: AppStyles.formLabel()),
          SizedBox(height: 6.h),
          CustomTextField(
            controller: costCRTL,
            hintText: '\$',
            height: AppStyles.standardHeight,
            fillHeight: true,
            keyboardType: TextInputType.number,
          ),

          SizedBox(height: 10.h),
          _buildDropdown(
            value: _selectedCostOption,
            hint: "Has Final Round?",
            items: costOptions,
            onChanged: (v) => setState(() => _selectedCostOption = v),
          ),

          if (_selectedCostOption == 'Has Final Deadline') ...[
            SizedBox(height: 10.h),
            Text('Final Deadline',
                style: AppStyles.formLabel()),
            SizedBox(height: 6.h),
            // Same date + time fields as Registration Open / Deadline.
            _dateTimeRow(finalDateCRTL, finalTimeCRTL),
            SizedBox(height: 10.h),
            Text('Late Fee',
                style: AppStyles.formLabel()),
            SizedBox(height: 6.h),
            CustomTextField(
              controller: lateFeeCRTL,
              hintText: '\$',
              height: AppStyles.standardHeight,
              fillHeight: true,
              keyboardType: TextInputType.number,
            ),
          ],
          
          SizedBox(height: 16.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(
                width: 164.w,
                child: CustomButton(
                  onTap: () {
                    if (addEventController.activeStepIndex.value > 0) {
                      addEventController.activeStepIndex.value--;
                    }
                  },
                  text: "Back",
                  color: AppColors.colorEDF2F4,
                  textColor: Colors.black,
                  borderColor: AppColors.buttonColor,
                ),
              ),
              SizedBox(
                width: 164.w,
                child: CustomButton(
                  onTap: () {
                    _saveDataToController();
                    if (addEventController.activeStepIndex.value < 4) {
                      addEventController.activeStepIndex.value++;
                    }
                  },
                  text: "Next",
                  borderColor: AppColors.buttonColor,
                  textColor: Colors.white,
                  color: AppColors.buttonColor,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
        ],
      ),
    );
  }

  Widget _dateTimeRow(TextEditingController date, TextEditingController time) {
    return Row(
      children: [
        Expanded(
          child: CustomTextField(
            prifixicon: IconButton(
              onPressed: () => _selectDate(context, date),
              icon: Icon(Icons.calendar_today_rounded, color: AppColors.primaryColor, size: 20.w),
            ),
            controller: date,
            hintText: 'Date',
            readOnly: true,
            fillHeight: true,
            onTab: () => _selectDate(context, date),
          ),
        ),
        SizedBox(width: 15.w),
        Expanded(
          child: CustomTextField(
            prifixicon: IconButton(
              onPressed: () => _selectTime(context, time),
              icon: Icon(Icons.watch_later_rounded, color: AppColors.primaryColor, size: 20.w),
            ),
            controller: time,
            hintText: 'Time',
            readOnly: true,
            fillHeight: true,
            onTab: () => _selectTime(context, time),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String? value,
    required String hint,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return Container(
      height: AppStyles.standardHeight,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      decoration: BoxDecoration(
        color: AppColors.fillColor,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: AppColors.primaryColor, width: 1.w),
      ),
      child: Center(
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            dropdownColor: AppColors.fillColor,
            borderRadius: BorderRadius.circular(8.r),
            hint: Text(hint, style: TextStyle(color: AppColors.hintColor, fontFamily: 'Poppins', fontSize: 13.sp)),
            icon: SvgPicture.asset(AppIcons.downArrowIcon, width: 16.w, color: AppColors.primaryColor),
            isExpanded: true,
            items: items.map((String v) => DropdownMenuItem(value: v, child: Text(v, style: TextStyle(color: Colors.black, fontSize: 13.sp)))).toList(),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      controller.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  Future<void> _selectTime(BuildContext context, TextEditingController controller) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      final now = DateTime.now();
      final dateTime = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
      controller.text = DateFormat('hh:mm a').format(dateTime);
    }
  }
}
