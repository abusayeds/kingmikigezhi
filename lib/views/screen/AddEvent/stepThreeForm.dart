import 'package:event_sharing/helpers/app_date_format.dart';
import 'package:event_sharing/helpers/app_feedback.dart';
import 'package:event_sharing/utils/style.dart';
import 'package:event_sharing/views/base/custom_button.dart';
import 'package:event_sharing/views/base/custom_text_field.dart';
import 'package:event_sharing/views/screen/AddEvent/InnerWidget/dotted_border_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../utils/app_colors.dart';
import '../../../../utils/app_icons.dart';
import 'controller/addEventController.dart';

class StepThreeForm extends StatefulWidget {
  const StepThreeForm({super.key});

  @override
  State<StepThreeForm> createState() => _StepThreeFormState();
}

class _StepThreeFormState extends State<StepThreeForm> {
  /// Criteria and their values, exactly as specified by the client.
  /// "All" is open to everyone and is stored as criteria Default with the
  /// label "All"; every other criteria stores the picked value as its label.
  static const Map<String, List<String>> _valuesByCriteria = {
    'All': ['Default'],
    'Age': ['6-12', '13-19', '20+'],
    'UTR': ['1.0-4.0', '4.1-8.0', '8.1-12', '12.1-16'],
    'Level': ['Beginner', 'Intermediate', 'Advanced I', 'Advanced II'],
    'Class': [
      'Senior master',
      'National master',
      'Expert',
      'Class A',
      'Class B',
      'Class C',
      'Class D',
      'Class E',
      'Class F',
      'Class G',
      'Class H',
      'Class I',
      'Class J',
    ],
  };

  /// Lower age bound of each Age value, stored as the group's number so
  /// age-based event filtering keeps working.
  static const Map<String, int> _ageMin = {'6-12': 6, '13-19': 13, '20+': 20};

  /// Labels for conditions saved by older app versions.
  static const Map<String, String> _conditionLabels = {
    'Equal': 'Equal',
    'UpTo': 'Up to',
    'DownTo': 'Down to',
    'Greater': 'Greater than',
    'GreaterAndEqual': 'Greater and equal',
    'Lower': 'Less than',
    'LowerAndEqual': 'Less and equal',
  };

  final List<String> roundTypeList = ['Preliminary', 'SemiFinal', 'Final'];
  final List<String> yesNoList = ['Yes', 'No'];

  // Controllers for Round
  final TextEditingController roundDateController = TextEditingController();
  final TextEditingController roundTimeController = TextEditingController();
  final TextEditingController roundCostController = TextEditingController();
  final TextEditingController roundLateFeeController = TextEditingController();
  final TextEditingController roundDescriptionController = TextEditingController();
  final TextEditingController rFinalDateController = TextEditingController();
  final TextEditingController rFinalTimeController = TextEditingController();

  final Addeventcontroller addeventcontroller = Get.find<Addeventcontroller>();

  /// Selected criteria: All | Age | UTR | Level | Class.
  String? _selectedCriteria;

  /// Selected value of [_selectedCriteria], e.g. "6-12" or "Class A".
  String? _selectedValue;
  String? _selectedRoundType;
  String? _selectedHasFinalDeadline;

  @override
  void initState() {
    super.initState();
    addeventcontroller.registerStepSaver(_saveDataToController);
    // DO NOT clear tempRounds here — IndexedStack keeps this widget alive,
    // so initState is only called once when the screen first loads.
    // Clearing here would wipe rounds only on first load, not on re-entry.
  }

  @override
  void dispose() {
    roundDateController.dispose();
    roundTimeController.dispose();
    roundCostController.dispose();
    roundLateFeeController.dispose();
    roundDescriptionController.dispose();
    rFinalDateController.dispose();
    rFinalTimeController.dispose();
    addeventcontroller.unregisterStepSaver(_saveDataToController);
    super.dispose();
  }

  /// Saves a group from [criteria] and [value] with a snapshot of the rounds
  /// added so far, then resets the form.
  void _storeGroup(String criteria, String value) {
    final isAll = criteria == 'All';
    // Deep-copy before clearing
    final snapshotRounds = addeventcontroller.tempRounds
        .map((r) => Map<String, dynamic>.from(r))
        .toList();

    addeventcontroller.addGroup(
      isAll ? 'All' : '$criteria: $value',
      isAll ? 'Default' : criteria,
      isAll ? 'Default' : 'Equal',
      criteria == 'Age' ? _ageMin[value] : null,
      snapshotRounds,
      valueLabel: isAll ? 'All' : value,
    );
    addeventcontroller.clearTempRounds();
    setState(() {
      _selectedCriteria = null;
      _selectedValue = null;
    });
  }

  void _saveDataToController() {
    // If the user added rounds but never pressed "Add" on the group,
    // auto-save them into a group so data isn't lost on Next.
    if (addeventcontroller.tempRounds.isNotEmpty) {
      final criteria = _selectedCriteria ?? 'All';
      final value = _selectedValue ?? _valuesByCriteria[criteria]!.first;
      _storeGroup(criteria, value);
    }
  }

  Widget _dropdownBox({
    required String hint,
    required String? value,
    required List<String> items,
    required ValueChanged<String?>? onChanged,
  }) {
    return Container(
      height: AppStyles.standardHeight,
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      decoration: BoxDecoration(
        color: AppColors.fillColor,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: AppColors.primaryColor, width: 1.w),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          hint: Text(hint, style: TextStyle(color: AppColors.hintColor, fontFamily: 'Poppins', fontSize: 13.sp)),
          icon: Icon(Icons.keyboard_arrow_down,
              size: 20.sp, color: AppColors.primaryColor),
          menuMaxHeight: 320.h,
          items: items
              .map((item) => DropdownMenuItem<String>(
                    value: item,
                    child: Text(item,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13.sp, color: Colors.black)),
                  ))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  /// Criteria summary: "All", "Age: 6-12", "Class: Class A". Groups saved by
  /// older versions without a preset label read "Age Up to 18".
  String _groupSummary(Map<String, dynamic> group) {
    final criteria = group['criteria']?.toString() ?? '';
    if (criteria == 'Default' || criteria.isEmpty) {
      return group['valueLabel']?.toString() == 'All' ? 'All' : 'Default';
    }
    final label = group['valueLabel']?.toString().trim() ?? '';
    if (label.isNotEmpty) return '$criteria: $label';
    final condition = _conditionLabels[group['condition']?.toString()] ?? '';
    return [criteria, condition, group['value']?.toString() ?? '']
        .where((part) => part.trim().isNotEmpty)
        .join(' ');
  }

  /// The group's own name in bold; its criteria follow in grey when the name
  /// does not already say it (e.g. "Junior Group  Age Up to 15").
  Widget _groupHeading(Map<String, dynamic> group) {
    final summary = _groupSummary(group);
    final name = group['name']?.toString().trim() ?? '';
    final showSummary = name.isNotEmpty &&
        name.toLowerCase() != summary.toLowerCase() &&
        !name.toLowerCase().contains(summary.toLowerCase());
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: name.isEmpty ? summary : name),
        if (showSummary)
          TextSpan(
            text: '   $summary',
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w400,
              color: AppColors.color808080,
            ),
          ),
      ]),
      style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
    );
  }

  void _addGroup() {
    if (_selectedCriteria == null || _selectedValue == null) {
      AppFeedback.validation('Choose a criteria and a value.');
      return;
    }
    // Rounds are optional: a group can be saved on its own.
    _storeGroup(_selectedCriteria!, _selectedValue!);
  }

  /// "Preliminary · 23-12-2026 · $50"
  String _roundLine(Map round) {
    final parsed = DateTime.tryParse(round['deadline']?.toString() ?? '');
    final date = parsed == null
        ? 'No deadline'
        : AppDateFormat.date(parsed);
    final cost = num.tryParse(round['cost']?.toString() ?? '') ?? 0;
    final costText =
        cost == cost.roundToDouble() ? cost.toInt().toString() : '$cost';
    return '${round['roundType']}  ·  $date  ·  \$$costText';
  }

  Widget _smallDelete(VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Padding(
        padding: EdgeInsets.all(6.w),
        child: SvgPicture.asset(AppIcons.trashIcon, width: 14.w, height: 14.w),
      ),
    );
  }

  /// Groups as the primary items; each group's rounds are indented under it.
  /// Every row uses the same height and the same gap.
  Widget _addedGroups() {
    final groups = addeventcontroller.groups;
    if (groups.isEmpty) {
      return const Padding(
          padding: EdgeInsets.all(16), child: Text('No groups added yet'));
    }
    final rowGap = 6.h;
    final children = <Widget>[];
    for (var idx = 0; idx < groups.length; idx++) {
      final group = groups[idx];
      final rounds = (group['rounds'] as List<dynamic>?) ?? [];
      if (idx > 0) {
        children.add(Divider(height: 2 * rowGap, color: AppColors.colorC8D7DE));
      }
      children.add(Padding(
        padding: EdgeInsets.symmetric(vertical: rowGap / 2),
        child: Row(
          children: [
            Icon(Icons.groups_rounded,
                size: 18.sp, color: AppColors.primaryColor),
            SizedBox(width: 8.w),
            Expanded(child: _groupHeading(group)),
            _smallDelete(() => addeventcontroller.removeGroup(idx)),
          ],
        ),
      ));
      if (rounds.isEmpty) {
        children.add(Padding(
          padding: EdgeInsets.only(left: 26.w, top: rowGap / 2, bottom: rowGap / 2),
          child: Text('No rounds',
              style: TextStyle(fontSize: 12.sp, color: AppColors.color808080)),
        ));
      }
      for (var roundIdx = 0; roundIdx < rounds.length; roundIdx++) {
        final round = rounds[roundIdx] as Map;
        children.add(Padding(
          padding: EdgeInsets.only(left: 26.w, top: rowGap / 2, bottom: rowGap / 2),
          child: Row(
            children: [
              Icon(Icons.subdirectory_arrow_right_rounded,
                  size: 16.sp, color: AppColors.color808080),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(_roundLine(round),
                    style: TextStyle(fontSize: 12.sp)),
              ),
              _smallDelete(() =>
                  addeventcontroller.removeRoundFromGroup(idx, roundIdx)),
            ],
          ),
        ));
      }
    }
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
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
                child: Text('Step 3: Group',
                    style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600)),
              ),
              Text('Define Group',
                  style: AppStyles.formLabel()),
              SizedBox(height: 6.h),
              Row(
                children: [
                  Expanded(
                    child: _dropdownBox(
                      hint: 'Criteria',
                      value: _selectedCriteria,
                      items: _valuesByCriteria.keys.toList(),
                      onChanged: (v) => setState(() {
                        _selectedCriteria = v;
                        final values = _valuesByCriteria[v] ?? const [];
                        // "All" has a single value; pick it straight away.
                        _selectedValue = values.length == 1 ? values.first : null;
                      }),
                    ),
                  ),
                  SizedBox(width: 15.w),
                  Expanded(
                    child: _dropdownBox(
                      hint: 'Value',
                      value: _selectedValue,
                      items: _valuesByCriteria[_selectedCriteria] ?? const [],
                      onChanged: _selectedCriteria == null
                          ? null
                          : (v) => setState(() => _selectedValue = v),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              CustomButton(
                color: AppColors.buttonA47059,
                borderColor: Colors.transparent,
                onTap: _addGroup,
                text: 'Add Group',
                textColor: AppColors.textColor,
              ),
              SizedBox(height: 12.h),
              Text('Added Groups',
                  style: AppStyles.formLabel()),
              SizedBox(height: 8.h),
              Obx(() => Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.colorEDF2F4,
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                  border: Border.all(color: AppColors.primaryColor, width: 1),
                ),
                child: _addedGroups(),
              )),
              SizedBox(height: 10.h),

              // ── Define Round ──
              DottedBorderContainer(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Define Round for Group',
                          style: AppStyles.formLabel()),
                      SizedBox(height: 8.h),

                      _buildDropdown(
                        value: _selectedRoundType,
                        hint: 'Select Round Type',
                        items: roundTypeList,
                        onChanged: (v) => setState(() => _selectedRoundType = v),
                      ),
                      SizedBox(height: 12.h),

                      Text("Deadline",
                          style: AppStyles.formLabel()),
                      SizedBox(height: 8.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: CustomTextField(
                              fillHeight: true,
                              prifixicon: IconButton(
                                  onPressed: () => _selectDate(context, roundDateController),
                                  icon: Icon(Icons.calendar_today_rounded, color: AppColors.primaryColor, size: 20.w)),
                              controller: roundDateController,
                              hintText: 'Date',
                              readOnly: true,
                            ),
                          ),
                          SizedBox(width: 15.w),
                          Expanded(
                            child: CustomTextField(
                              fillHeight: true,
                              prifixicon: IconButton(
                                  onPressed: () => _selectTime(context, roundTimeController),
                                  icon: Icon(Icons.watch_later_rounded, color: AppColors.primaryColor, size: 20.w)),
                              controller: roundTimeController,
                              hintText: 'Time',
                              readOnly: true,
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 12.h),
                      Text("Cost",
                          style: AppStyles.formLabel()),
                      SizedBox(height: 8.h),
                      CustomTextField(
                        controller: roundCostController,
                        hintText: '\$',
                        fillHeight: true,
                        keyboardType: TextInputType.number,
                      ),
                      SizedBox(height: 12.h),
                      _buildDropdown(
                        value: _selectedHasFinalDeadline,
                        hint: 'Has Final Round?',
                        items: yesNoList,
                        onChanged: (v) => setState(() => _selectedHasFinalDeadline = v),
                      ),

                      if (_selectedHasFinalDeadline == 'Yes') ...[
                        SizedBox(height: 12.h),
                        Text("Final Deadline",
                            style: AppStyles.formLabel()),
                        SizedBox(height: 8.h),
                        // Same date + time fields as the round deadline (12-31).
                        Row(
                          children: [
                            Expanded(
                              child: CustomTextField(
                                fillHeight: true,
                                prifixicon: IconButton(
                                    onPressed: () => _selectDate(context, rFinalDateController),
                                    icon: Icon(Icons.calendar_today_rounded, color: AppColors.primaryColor, size: 20.w)),
                                controller: rFinalDateController,
                                hintText: 'Date',
                                readOnly: true,
                                onTab: () => _selectDate(context, rFinalDateController),
                              ),
                            ),
                            SizedBox(width: 15.w),
                            Expanded(
                              child: CustomTextField(
                                fillHeight: true,
                                prifixicon: IconButton(
                                    onPressed: () => _selectTime(context, rFinalTimeController),
                                    icon: Icon(Icons.watch_later_rounded, color: AppColors.primaryColor, size: 20.w)),
                                controller: rFinalTimeController,
                                hintText: 'Time',
                                readOnly: true,
                                onTab: () => _selectTime(context, rFinalTimeController),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12.h),
                        Text("Late fee",
                            style: AppStyles.formLabel()),
                        SizedBox(height: 8.h),
                        CustomTextField(
                          controller: roundLateFeeController,
                          hintText: '\$',
                          fillHeight: true,
                          keyboardType: TextInputType.number,
                        ),
                      ],

                      SizedBox(height: 12.h),
                      Text("Description",
                          style: AppStyles.formLabel()),
                      SizedBox(height: 8.h),
                      CustomTextField(
                        controller: roundDescriptionController,
                        hintText: 'Round Description...',
                        fillHeight: true,
                      ),

                      SizedBox(height: 16.h),
                      CustomButton(
                        color: AppColors.buttonA47059,
                        borderColor: Colors.white,
                        onTap: () {
                          if (_selectedRoundType == null || roundDateController.text.isEmpty) {
                            AppFeedback.validation(
                              'Select a round type and deadline date.',
                            );
                            return;
                          }
                          addeventcontroller.addTempRound(
                            roundType: _selectedRoundType!,
                            date: roundDateController.text,
                            time: roundTimeController.text,
                            cost: double.tryParse(roundCostController.text) ?? 0,
                            hasFinalDeadline: _selectedHasFinalDeadline == 'Yes',
                            fDate: rFinalDateController.text,
                            fTime: rFinalTimeController.text,
                            lateFee: double.tryParse(roundLateFeeController.text) ?? 0,
                            description: roundDescriptionController.text,
                          );
                          // Reset round fields
                          roundDateController.clear();
                          roundTimeController.clear();
                          roundCostController.clear();
                          roundLateFeeController.clear();
                          roundDescriptionController.clear();
                          rFinalDateController.clear();
                          rFinalTimeController.clear();
                          setState(() {
                            _selectedRoundType = null;
                            _selectedHasFinalDeadline = null;
                          });
                        },
                        text: "Add Round to Group",
                        textColor: Colors.white,
                      ),
                      SizedBox(height: 10.h),
                      Text("Rounds added to current group:",
                          style: AppStyles.formLabel()),
                      SizedBox(height: 8.h),
                      Obx(() => Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: addeventcontroller.tempRounds.isEmpty 
                          ? const Text("No rounds added")
                          : Column(
                              children: addeventcontroller.tempRounds.map((r) => Text("• ${r['roundType']} - ${_formatDeadline(r['deadline'])}")).toList(),
                            ),
                      )),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(
                    child: CustomButton(
                      onTap: () {
                        if (addeventcontroller.activeStepIndex.value > 0) {
                          addeventcontroller.activeStepIndex.value--;
                        }
                      },
                      text: "Back",
                      color: AppColors.fillColor,
                      textColor: Colors.black,
                      borderColor: AppColors.buttonColor,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: CustomButton(
                      onTap: () {
                        _saveDataToController();
                        if (addeventcontroller.activeStepIndex.value < 4) {
                          addeventcontroller.activeStepIndex.value++;
                        }
                      },
                      text: "Next",
                      textColor: Colors.white,
                      borderColor: AppColors.buttonColor,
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

  // Show "2026-09-01T11:53" instead of "2026-09-01T11:53:00.000Z"
  String _formatDeadline(dynamic deadline) {
    final raw = deadline?.toString() ?? '';
    if (raw.isEmpty) return 'No deadline';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return DateFormat("yyyy-MM-dd'T'HH:mm").format(parsed);
  }

  Widget _buildDropdown({
    required String? value,
    required String hint,
    required List<String> items,
    required void Function(String?)? onChanged,
  }) {
    return Container(
      height: AppStyles.standardHeight,
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      decoration: BoxDecoration(
        color: AppColors.fillColor,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: AppColors.primaryColor, width: 1.w),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          dropdownColor: AppColors.fillColor,
          borderRadius: BorderRadius.circular(8.r),
          hint: Text(hint, style: TextStyle(color: AppColors.hintColor, fontFamily: 'Poppins', fontSize: 13.sp)),
          icon: SvgPicture.asset(AppIcons.downArrowIcon, width: 16.w, color: AppColors.primaryColor),
          isExpanded: true,
          items: items
              .map((v) => DropdownMenuItem(value: v, child: Text(v, style: TextStyle(color: Colors.black, fontSize: 13.sp))))
              .toList(),
          onChanged: onChanged,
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
      setState(() {
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
      });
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
      setState(() {
        controller.text = DateFormat('hh:mm a').format(dateTime);
      });
    }
  }
}
