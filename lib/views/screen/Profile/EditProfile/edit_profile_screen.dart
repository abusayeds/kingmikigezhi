import 'package:event_sharing/views/screen/AddEvent/InnerWidget/dotted_border_container.dart';
import 'dart:io';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:event_sharing/controllers/auth_controller.dart';
import 'package:event_sharing/helpers/app_feedback.dart';
import 'package:event_sharing/utils/phone_utils.dart';
import 'package:event_sharing/utils/style.dart';
import 'package:event_sharing/views/base/skillItem.dart';
import 'package:event_sharing/views/geo/widgets/country_state_city_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../utils/app_colors.dart';
import '../../../../utils/app_icons.dart';
import '../../../../utils/app_images.dart';
import '../../../../utils/app_strings.dart';
import '../../../base/app_remote_image.dart';
import '../../../base/custom_button.dart';
import '../../../base/custom_text.dart';
import '../../../base/custom_text_field.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final AuthController _authController = Get.find<AuthController>();

  final _accountIdController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();

  Uint8List? _image;
  File? selectedIMage;
  String? existingProfilePicture;

  String? selectedDay;
  String? selectedMonth;
  String? selectedYear;

  final List<String> _days =
      List.generate(31, (i) => (i + 1).toString().padLeft(2, '0'));
  final List<String> _months =
      List.generate(12, (i) => (i + 1).toString().padLeft(2, '0'));
  final List<String> _years =
      List.generate(100, (i) => (DateTime.now().year - i).toString());

  String locationCountry = '';
  String locationState = '';
  String locationCity = '';

  final TextEditingController phoneNumberController = TextEditingController();

  // Key forces CountryCodePicker to rebuild when ISO changes via detection.
  Key _countryPickerKey = const ValueKey('BD');
  String selectedCountryCodes = '+880';
  String selectedCountryIso = 'BD';
  String selectedGender = '';
  List<String> skills = [];

  String? _selectedStartYear;
  String? _selectedProgramId;
  /// When non-null, the Add button updates this skill instead of appending.
  String? _editingSkillLabel;

  /// True once the form has been filled from a real profile payload.
  bool _prefilled = false;
  Worker? _profileWorker;

  @override
  void initState() {
    super.initState();
    _loadProfileData();

    // The profile is loaded asynchronously. Without this, opening Edit before
    // the request finishes left phone country code, skills and location empty.
    _profileWorker = ever<Map<String, dynamic>?>(
      _authController.userProfile,
      (profile) {
        if (!mounted || _prefilled || profile == null) return;
        setState(_loadProfileData);
      },
    );
    if (_authController.userProfile.value == null) {
      _authController.fetchUserProfile();
    }

    if (_authController.editOptionPrograms.isEmpty ||
        _authController.editOptionYears.isEmpty) {
      _authController.fetchEditOptions();
    }
  }

  Future<void> _beginEditSkill(String skill) async {
    if (_authController.editOptionPrograms.isEmpty ||
        _authController.editOptionYears.isEmpty) {
      await _authController.fetchEditOptions();
    }

    final match = RegExp(r'^(.*) since (\d{4})$').firstMatch(skill.trim());
    if (match == null) {
      AppFeedback.validation(
        'Could not edit this skill. Remove it and add it again.',
      );
      return;
    }

    final programName = match.group(1)!.trim();
    final year = match.group(2)!;

    String? programId;
    for (final p in _authController.editOptionPrograms) {
      if ((p['name'] ?? '').trim() == programName) {
        programId = p['id'];
        break;
      }
    }

    final yearAvailable =
        _authController.editOptionYears.any((y) => y.toString() == year);

    // Keep the skill visible while it is being edited — removing it here made
    // it look deleted if the user never pressed Update.
    setState(() {
      _editingSkillLabel = skill;
      _selectedProgramId = programId;
      _selectedStartYear = yearAvailable ? year : null;
    });

    if (programId == null || !yearAvailable) {
      AppFeedback.info(
        'Choose the program and year above, then tap Update.',
      );
    } else {
      AppFeedback.info(
        'Update Start Year or Program above, then tap Update.',
      );
    }
  }

  void _cancelSkillEdit() {
    setState(() {
      _editingSkillLabel = null;
      _selectedProgramId = null;
      _selectedStartYear = null;
    });
  }

  void _addOrUpdateSkill() {
    if (_selectedProgramId == null || _selectedStartYear == null) {
      AppFeedback.validation('Select both a Start Year and a Program.');
      return;
    }

    final programName = _authController.editOptionPrograms
            .firstWhere(
              (p) => p['id'] == _selectedProgramId,
              orElse: () => {'name': ''},
            )['name'] ??
        '';
    if (programName.isEmpty) {
      AppFeedback.validation('Select a valid program.');
      return;
    }

    final label = '$programName since $_selectedStartYear';

    // One entry per program — the backend keys skills on (user, programName).
    final duplicateIndex = skills.indexWhere(
      (s) => s != _editingSkillLabel && _programNameOf(s) == programName,
    );
    if (duplicateIndex != -1) {
      AppFeedback.validation('$programName is already in your skills.');
      return;
    }

    setState(() {
      if (_editingSkillLabel != null) {
        final index = skills.indexOf(_editingSkillLabel!);
        if (index != -1) {
          skills[index] = label;
        } else if (!skills.contains(label)) {
          skills.add(label);
        }
      } else if (!skills.contains(label)) {
        skills.add(label);
      }
      _editingSkillLabel = null;
      _selectedProgramId = null;
      _selectedStartYear = null;
    });
  }

  /// "Chess since 2020" -> "Chess"
  String _programNameOf(String skillLabel) {
    final match = RegExp(r'^(.*) since (\d{4})$').firstMatch(skillLabel.trim());
    return (match?.group(1) ?? skillLabel).trim();
  }

  void _loadProfileData() {
    final profile = _authController.userProfile.value;
    if (profile != null) {
      _prefilled = true;
      _accountIdController.text = profile['accountId']?.toString() ?? '';
      _firstNameController.text = profile['firstName'] ?? '';
      _lastNameController.text = profile['lastName'] ?? '';
      // Public display name is shown as @username; default @first.last.
      final uname = (profile['username'] ?? '').toString().trim();
      final first = (profile['firstName'] ?? '').toString().trim();
      final last = (profile['lastName'] ?? '').toString().trim();
      _usernameController.text = uname.isNotEmpty
          ? '@$uname'
          : '@${[first, last].where((e) => e.isNotEmpty).join('.')}';
      _emailController.text = profile['email'] ?? '';
      existingProfilePicture = profile['profilePicture'];

      final gender = profile['gender'] ?? '';
      selectedGender =
          gender == 'MALE' ? 'Male' : (gender == 'FEMALE' ? 'Female' : '');

      final birthDate = profile['birthDate'] ?? '';
      if (birthDate.isNotEmpty) {
        try {
          final date = DateTime.parse(birthDate);
          selectedDay = date.day.toString().padLeft(2, '0');
          selectedMonth = date.month.toString().padLeft(2, '0');
          selectedYear = date.year.toString();
        } catch (_) {}
      }

      locationCountry = profile['country']?.toString() ?? '';
      locationState = profile['state']?.toString() ?? '';
      locationCity = profile['city']?.toString() ?? '';

      final phoneNumber = (profile['phoneNumber'] ?? '').toString();
      if (phoneNumber.isNotEmpty) {
        final detected = PhoneUtils.resolveCountry(
          phoneNumber,
          savedIso: profile['phoneCountryIso']?.toString(),
          locationCountry: locationCountry,
        );
        if (detected != null) {
          selectedCountryIso = detected.iso;
          selectedCountryCodes = detected.dialCode;
          _countryPickerKey = ValueKey(detected.iso);
          phoneNumberController.text =
              PhoneUtils.stripDialCode(phoneNumber, detected.dialCode);
        } else {
          phoneNumberController.text = phoneNumber;
        }
      }

      final skillsList = profile['skillLabels'] as List?;
      if (skillsList != null) {
        skills = skillsList.map((e) => e.toString()).toList();
      }
    }
  }

  /// When the user types or pastes a full number ("+1 123..."), move the
  /// dial code into the flag box so the number field only holds the local
  /// part. Keeps the picked flag when the dial code is the same, so typing
  /// "+1" with the US flag selected does not switch it to Canada.
  void _onPhoneNumberChanged(String value) {
    final detected = PhoneUtils.detectCountry(value);
    if (detected == null) return;
    final sameCode = detected.dialCode == selectedCountryCodes;
    final local = PhoneUtils.stripDialCode(value, detected.dialCode);
    setState(() {
      if (!sameCode) {
        selectedCountryIso = detected.iso;
        selectedCountryCodes = detected.dialCode;
        _countryPickerKey = ValueKey(detected.iso);
      }
      phoneNumberController.value = TextEditingValue(
        text: local,
        selection: TextSelection.collapsed(offset: local.length),
      );
    });
  }

  @override
  void dispose() {
    _profileWorker?.dispose();
    _accountIdController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    phoneNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: Colors.black, size: 18.w),
          onPressed: () {
            Get.back();
          },
        ),
        title: CustomText(
          text: 'Edit account',
          fontWeight: FontWeight.bold,
          fontsize: 18.sp,
        ),
        centerTitle: true,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 22.h),
                  Center(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Obx(() {
                          final profile = _authController.userProfile.value;
                          final profilePicture = profile?['profilePicture'] ?? profile?['image'];
                          
                          return _image != null
                              ? Container(
                                  width: 120.w,
                                  height: 120.h,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.rectangle,
                                      border: Border.all(
                                          width: 2.w, color: AppColors.white),
                                      image: DecorationImage(
                                          image: MemoryImage(_image!),
                                          fit: BoxFit.cover)),
                                )
                              : Container(
                                  width: 120.w,
                                  height: 120.h,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.rectangle,
                                      color: Colors.grey[200],
                                      border: Border.all(
                                          width: 2.w, color: AppColors.white)),
                                  child: profilePicture != null &&
                                          profilePicture.toString().isNotEmpty
                                      ? AppRemoteImage(
                                          url: profilePicture,
                                          fit: BoxFit.cover,
                                          width: 120.w,
                                          height: 120.h,
                                        )
                                      : Image.asset(
                                          AppImages.logo,
                                          fit: BoxFit.cover,
                                          width: 120.w,
                                          height: 120.h,
                                        ),
                                );
                        }),
                        Positioned(
                            bottom: -5.h,
                            right: -5.w,
                            child: GestureDetector(
                                onTap: () {
                                  showImagePickerOption(context);
                                },
                                child: SvgPicture.asset(AppIcons.editFram)))
                      ],
                    ),
                  ),
                  _label('Account ID'),
                  _buildEditableTextField(
                    controller: _accountIdController,
                    hintText: 'Account ID',
                    // Account ID cannot be changed.
                    isEditable: false,
                    onTap: () {},
                  ),
                  _label('First Name'),
                  _buildEditableTextField(
                    controller: _firstNameController,
                    hintText: 'First Name',
                    isEditable: true,
                    onTap: () {},
                  ),
                  _label('Last Name'),
                  _buildEditableTextField(
                    controller: _lastNameController,
                    hintText: 'Last Name',
                    isEditable: true,
                    onTap: () {},
                  ),
                  _label('Public display name'),
                  _buildEditableTextField(
                    controller: _usernameController,
                    hintText: 'Username',
                    isEditable: true,
                    onTap: () {},
                  ),
                  _label('Gender'),
                  _dropdownField<String>(
                    value: selectedGender.isEmpty ? null : selectedGender,
                    hint: 'Select Gender',
                    items: const ['Male', 'Female']
                        .map((g) => DropdownMenuItem<String>(
                            value: g, child: Text(g)))
                        .toList(),
                    onChanged: (v) => setState(() => selectedGender = v ?? ''),
                  ),
                  _label('Birthday'),
                  Row(
                    children: [
                      Expanded(
                        child: _buildBirthdayDropdown(
                          hint: 'Day',
                          value: selectedDay,
                          items: _days,
                          onChanged: (v) => setState(() => selectedDay = v),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: _buildBirthdayDropdown(
                          hint: 'Month',
                          value: selectedMonth,
                          items: _months,
                          onChanged: (v) => setState(() => selectedMonth = v),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: _buildBirthdayDropdown(
                          hint: 'Year',
                          value: selectedYear,
                          items: _years,
                          onChanged: (v) => setState(() => selectedYear = v),
                        ),
                      ),
                    ],
                  ),
                  _label('Email'),
                  CustomTextField(
                    keyboardType: TextInputType.text,
                    controller: _emailController,
                    hintText: 'email@example.com',
                    readOnly: true,
                    fillHeight: true,
                  ),
                  _label('Phone Number'),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        // Same fill, border and radius as CustomTextField so the
                        // code box lines up with the number field beside it.
                        height: _fieldHeight,
                        decoration: BoxDecoration(
                            color: AppColors.fillColor,
                            border: Border.all(
                                width: 1.w, color: AppColors.primaryColor),
                            borderRadius: BorderRadius.circular(8.r)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            SizedBox(
                              height: _fieldHeight,
                              child: CountryCodePicker(
                                key: _countryPickerKey,
                                showFlag: true,
                                hideMainText: true,
                                showFlagDialog: true,
                                onChanged: (countryCode) {
                                  setState(() {
                                    selectedCountryCodes =
                                        countryCode.dialCode ??
                                            selectedCountryCodes;
                                    selectedCountryIso =
                                        countryCode.code ?? selectedCountryIso;
                                    _countryPickerKey =
                                        ValueKey(selectedCountryIso);
                                  });
                                },
                                initialSelection: selectedCountryIso,
                                favorite: const ['+880', 'BD'],
                                showCountryOnly: false,
                                showOnlyCountryWhenClosed: false,
                                alignLeft: false,
                              ),
                            ),
                            Padding(
                                padding: EdgeInsets.only(right: 5.w),
                                child: _dropdownArrow)
                          ],
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: CustomTextField(
                          fillHeight: true,
                          controller: phoneNumberController,
                          keyboardType: TextInputType.phone,
                          hintText: AppStrings.phoneNumberHintText,
                          onChanged: _onPhoneNumberChanged,
                        ),
                      ),
                    ],
                  ),
                  CountryStateCityPicker(
                    initialCountry: locationCountry,
                    initialState: locationState,
                    initialCity: locationCity,
                    onChanged: (country, state, city) {
                      setState(() {
                        locationCountry = country?.name ?? '';
                        locationState = state?.name ?? '';
                        locationCity = city?.name ?? '';
                      });
                    },
                  ),
                  SizedBox(height: 12.h),
                  // Skill section in a dashed box, like the design.
                  DottedBorderContainer(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Skill'),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Start Year',
                                        style: AppStyles.fontSize16(
                                            fontWeight: FontWeight.w600)),
                                    SizedBox(height: 6.h),
                                    Obx(() {
                                      final years =
                                          _authController.editOptionYears;
                                      return _dropdownField<String>(
                                        value: _selectedStartYear,
                                        hint: 'Year',
                                        items: years
                                            .map((y) => DropdownMenuItem<String>(
                                                  value: y.toString(),
                                                  child: Text(y.toString()),
                                                ))
                                            .toList(),
                                        onChanged: years.isNotEmpty
                                            ? (v) => setState(
                                                () => _selectedStartYear = v)
                                            : null,
                                      );
                                    }),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Program',
                                        style: AppStyles.fontSize16(
                                            fontWeight: FontWeight.w600)),
                                    SizedBox(height: 6.h),
                                    Obx(() {
                                      final programs =
                                          _authController.editOptionPrograms;
                                      return _dropdownField<String>(
                                        value: _selectedProgramId,
                                        hint: 'Program',
                                        items: programs
                                            .map((p) => DropdownMenuItem<String>(
                                                  value: p['id'],
                                                  child: Text(p['name'] ?? '',
                                                      overflow:
                                                          TextOverflow.ellipsis),
                                                ))
                                            .toList(),
                                        onChanged: programs.isNotEmpty
                                            ? (v) => setState(
                                                () => _selectedProgramId = v)
                                            : null,
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 10.h),
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 8.h),
                            child: Row(
                              children: [
                                Expanded(
                                  child: CustomButton(
                                    color: AppColors.buttonA47059,
                                    borderColor: Colors.white,
                                    onTap: _addOrUpdateSkill,
                                    text: _editingSkillLabel != null
                                        ? "Update"
                                        : "Add",
                                    textColor: Colors.white,
                                  ),
                                ),
                                if (_editingSkillLabel != null) ...[
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: CustomButton(
                                      color: AppColors.fillColor,
                                      borderColor: AppColors.primaryColor,
                                      onTap: _cancelSkillEdit,
                                      text: "Cancel",
                                      textColor: AppColors.primaryColor,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          SizedBox(height: 8.h),
                          Text('Added Skill',
                              style: AppStyles.fontSize16(
                                  fontWeight: FontWeight.w600)),
                          SizedBox(height: 8.h),
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.colorEDF2F4,
                              borderRadius:
                                  BorderRadius.all(Radius.circular(8.r)),
                              border: Border.all(
                                  color: AppColors.primaryColor, width: 1.w),
                            ),
                            child: skills.isEmpty
                                ? Padding(
                                    padding: EdgeInsets.all(16.h),
                                    child: Text('No skills added',
                                        style: AppStyles.fontSize14(
                                            color: AppColors.color414141)),
                                  )
                                : Padding(
                                    padding: EdgeInsets.all(8.r),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: skills.map((skill) {
                                        return SkillRowWidget(
                                            leadingText: skill,
                                            editIconPath:
                                                AppIcons.editIcon,
                                            deleteIconPath:
                                                AppIcons.trashIcon,
                                            onEditTap: () =>
                                                _beginEditSkill(skill),
                                            onDeleteTap: () {
                                              setState(() {
                                                if (_editingSkillLabel ==
                                                    skill) {
                                                  _editingSkillLabel = null;
                                                  _selectedProgramId = null;
                                                  _selectedStartYear = null;
                                                }
                                                skills.remove(skill);
                                              });
                                            });
                                      }).toList(),
                                    ),
                                  ),
                          ),
                          SizedBox(height: 10.h),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Obx(() => CustomButton(
                        color: AppColors.buttonA47059,
                        borderColor: Colors.white,
                        loading: _authController.isLoading.value,
                        onTap: _updateProfile,
                        text: "Update Profile",
                        textColor: Colors.white,
                      )),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBirthdayDropdown({
    required String hint,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    final safeValue = (value != null && items.contains(value)) ? value : null;
    return _dropdownField<String>(
      value: safeValue,
      hint: hint,
      // Narrow boxes: a little less side padding so "1998" fits.
      horizontalPadding: 12.w,
      items: items
          .map((e) => DropdownMenuItem<String>(value: e, child: Text(e)))
          .toList(),
      onChanged: onChanged,
    );
  }

  // ── One look for every input on this form ─────────────────────────────────
  // Text fields (CustomTextField with fillHeight) and dropdowns share the same
  // height, border, fill, radius, padding, font and arrow, so they line up.

  double get _fieldHeight => AppStyles.standardHeight;

  TextStyle get _fieldTextStyle => TextStyle(
      fontFamily: 'Poppins', fontSize: 13.sp, color: Colors.black);

  TextStyle get _fieldHintStyle => TextStyle(
      fontFamily: 'Poppins', fontSize: 13.sp, color: AppColors.hintColor);

  BoxDecoration get _fieldDecoration => BoxDecoration(
        color: AppColors.fillColor,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: AppColors.primaryColor, width: 1.w),
      );

  Widget get _dropdownArrow => SvgPicture.asset(
        AppIcons.downArrowIcon,
        width: 16.w,
        height: 16.w,
        colorFilter: ColorFilter.mode(AppColors.primaryColor, BlendMode.srcIn),
      );

  Widget _label(String text) {
    return Padding(
      padding: EdgeInsets.only(top: 12.h, bottom: 6.h),
      child: Text(text,
          style: AppStyles.fontSize16(fontWeight: FontWeight.w600)),
    );
  }

  Widget _dropdownField<T>({
    required T? value,
    required String hint,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?>? onChanged,
    double? horizontalPadding,
  }) {
    return Container(
      height: _fieldHeight,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding ?? 16.w),
      decoration: _fieldDecoration,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          value: value,
          icon: _dropdownArrow,
          iconSize: 16.w,
          style: _fieldTextStyle,
          dropdownColor: AppColors.fillColor,
          borderRadius: BorderRadius.circular(8.0),
          hint: Text(hint, style: _fieldHintStyle),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildEditableTextField({
    required TextEditingController controller,
    required String hintText,
    required bool isEditable,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AbsorbPointer(
        absorbing: !isEditable,
        child: CustomTextField(
          controller: controller,
          hintText: hintText,
          readOnly: !isEditable,
          fillHeight: true,
        ),
      ),
    );
  }

  Future<void> _updateProfile() async {
    String genderApi = '';
    if (selectedGender == 'Male') {
      genderApi = 'MALE';
    } else if (selectedGender == 'Female') {
      genderApi = 'FEMALE';
    }

    String? birthDate;
    if (selectedDay != null &&
        selectedMonth != null &&
        selectedYear != null) {
      birthDate =
          '$selectedYear-$selectedMonth-${selectedDay}T00:00:00.000Z';
    }

    final fullPhone = PhoneUtils.formatWithDialCode(
      selectedCountryCodes,
      phoneNumberController.text,
    );

    final success = await _authController.updateProfile(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      gender: genderApi,
      birthDate: birthDate,
      phoneNumber: fullPhone.isNotEmpty ? fullPhone : null,
      country: locationCountry,
      state: locationState,
      city: locationCity,
      username:
          _usernameController.text.trim().replaceFirst(RegExp(r'^@+'), ''),
      accountId: _accountIdController.text.trim(),
      imagePath: selectedIMage?.path,
      skills: skills,
      phoneCountryIso: fullPhone.isNotEmpty ? selectedCountryIso : null,
    );

    // Navigator.pop, not Get.back(): Get.back() closes the open
    // "Profile updated" snackbar instead of this screen, so the user stayed
    // here and thought saving had not worked.
    if (success && mounted) {
      Navigator.of(context).pop();
    }
  }

  void showImagePickerOption(BuildContext context) {
    showModalBottomSheet(
        backgroundColor: AppColors.backgroundColor,
        context: context,
        builder: (builder) {
          return Padding(
            padding: const EdgeInsets.all(18.0),
            child: SizedBox(
              width: MediaQuery.of(context).size.width,
              height: MediaQuery.of(context).size.height / 4.2,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        _pickImageFromGallery();
                      },
                      child: SizedBox(
                        child: Column(
                          children: [
                            Icon(
                              Icons.image,
                              size: 50.w,
                              color: AppColors.primaryColor,
                            ),
                            const CustomText(text: 'Gallery')
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        _pickImageFromCamera();
                      },
                      child: SizedBox(
                        child: Column(
                          children: [
                            Icon(Icons.camera_alt,
                                size: 50.w, color: AppColors.primaryColor),
                            const CustomText(text: 'Camera')
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
  }

  Future _pickImageFromGallery() async {
    final returnImage =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (returnImage == null) return;
    setState(() {
      selectedIMage = File(returnImage.path);
      _image = File(returnImage.path).readAsBytesSync();
    });
    Get.back();
  }

  Future _pickImageFromCamera() async {
    final returnImage =
        await ImagePicker().pickImage(source: ImageSource.camera);
    if (returnImage == null) return;
    setState(() {
      selectedIMage = File(returnImage.path);
      _image = File(returnImage.path).readAsBytesSync();
    });
    Get.back();
  }
}
