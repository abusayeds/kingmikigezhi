import 'dart:io';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:event_sharing/controllers/auth_controller.dart';
import 'package:event_sharing/controllers/family_controller.dart';
import 'package:event_sharing/helpers/route_args.dart';
import 'package:event_sharing/utils/phone_utils.dart';
import 'package:event_sharing/utils/relationship_label.dart';
import 'package:event_sharing/utils/style.dart';
import 'package:event_sharing/views/base/skillItem.dart';
import 'package:event_sharing/views/geo/widgets/country_state_city_picker.dart';
import 'package:event_sharing/views/screen/AddEvent/InnerWidget/dotted_border_container.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../utils/app_constants.dart';
import '../../../../utils/app_colors.dart';
import '../../../../utils/app_icons.dart';
import '../../../../utils/app_images.dart';
import '../../../../utils/app_strings.dart';
import '../../../base/custom_button.dart';
import '../../../base/custom_text.dart';
import '../../../base/custom_text_field.dart';

class CreateMemberProfileScreen extends StatefulWidget {
  const CreateMemberProfileScreen({super.key});

  @override
  State<CreateMemberProfileScreen> createState() =>
      _CreateMemberProfileScreenState();
}

class _CreateMemberProfileScreenState extends State<CreateMemberProfileScreen> {
  Uint8List? _image;
  File? selectedImage;
  String? _selectedRelationship;

  // API relationShip values, shown as Child, Spouse, Grandchild, Other
  // (see relationshipLabel).
  final List<String> relationshipList = [
    'ChildStephanie',
    'Spous',
    'ChildSophia',
    'Other',
  ];

  // Birthday: picked from dropdowns (same as Edit Account).
  String? selectedDay;
  String? selectedMonth;
  String? selectedYear;
  final List<String> _days =
      List.generate(31, (i) => (i + 1).toString().padLeft(2, '0'));
  final List<String> _months =
      List.generate(12, (i) => (i + 1).toString().padLeft(2, '0'));
  final List<String> _years =
      List.generate(100, (i) => (DateTime.now().year - i).toString());

  // Location: picked with the Country / State / City picker.
  String locationCountry = '';
  String locationState = '';
  String locationCity = '';

  late FamilyController _familyController;
  late AuthController _authController;
  String? familyId;

  final TextEditingController phoneNumberController = TextEditingController();

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confrimPasswordController =
      TextEditingController();

  final TextEditingController accountIdController = TextEditingController();
  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController displayNameController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();

  String selectedCountryCodes = '+880';
  String selectedCountryIso = 'BD';
  String selectedGender = '';
  List<String> skills = [];
  String? _selectedStartYear;
  String? _selectedProgramId;
  bool isIndependent = false;

  @override
  void initState() {
    super.initState();
    _familyController = Get.find<FamilyController>();
    _authController = Get.find<AuthController>();
    final argFamilyId = routeArgString('familyId');
    familyId = argFamilyId.isEmpty ? null : argFamilyId;

    if (_authController.editOptionPrograms.isEmpty ||
        _authController.editOptionYears.isEmpty) {
      _authController.fetchEditOptions();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (familyId != null && familyId!.isNotEmpty) return;
      await _familyController.fetchFamilies();
      if (!mounted) return;
      if (_familyController.families.isNotEmpty) {
        setState(() => familyId = _familyController.families.first.id);
      }
    });
  }

  @override
  void dispose() {
    phoneNumberController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confrimPasswordController.dispose();
    accountIdController.dispose();
    fullNameController.dispose();
    lastNameController.dispose();
    displayNameController.dispose();
    usernameController.dispose();
    super.dispose();
  }

  void _onPhoneNumberChanged(String value) {
    final detected = PhoneUtils.detectCountry(value);
    if (detected != null && detected.iso != selectedCountryIso) {
      setState(() {
        selectedCountryIso = detected.iso;
        selectedCountryCodes = detected.dialCode;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: CustomText(
          text: AppStrings.createProfile.tr,
          fontWeight: FontWeight.w500,
          fontsize: 18.sp,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: Colors.black, size: 18.w),
          onPressed: () => Get.back(),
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
                        // Circular head image at a size that matches the rest
                        // of the profile screens. The placeholder logo is
                        // contained (not cropped) so it never looks oversized.
                        Container(
                          width: 96.w,
                          height: 96.w,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.colorEDF2F4,
                            border:
                                Border.all(width: 2.w, color: AppColors.white),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _image != null
                              ? Image.memory(
                                  _image!,
                                  fit: BoxFit.cover,
                                  width: 96.w,
                                  height: 96.w,
                                )
                              : Padding(
                                  padding: EdgeInsets.all(18.w),
                                  child: Image.asset(
                                    AppImages.logo,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                        ),
                        Positioned(
                          bottom: -2.h,
                          right: -2.w,
                          child: GestureDetector(
                            onTap: () => showImagePickerOption(context),
                            child: SvgPicture.asset(AppIcons.editFram),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _label('Relationship', required: true),
                  _dropdownField<String>(
                    value: _selectedRelationship,
                    hint: 'Select Relationship',
                    items: relationshipList
                        .map((value) => DropdownMenuItem<String>(
                              value: value,
                              child: Text(relationshipLabel(value)),
                            ))
                        .toList(),
                    onChanged: (newValue) =>
                        setState(() => _selectedRelationship = newValue),
                  ),
                  // Account ID is given by the system after the profile is
                  // created: disabled and blank here (client comment 12-31).
                  _label('Account Id'),
                  CustomTextField(
                    controller: accountIdController,
                    hintText: '',
                    readOnly: true,
                    fillHeight: true,
                  ),
                  _label('First Name', required: true),
                  CustomTextField(
                    controller: fullNameController,
                    hintText: 'First name',
                    fillHeight: true,
                    onChanged: (_) => _syncDisplayName(),
                  ),
                  _label('Last Name', required: true),
                  CustomTextField(
                    controller: lastNameController,
                    hintText: 'Last name',
                    fillHeight: true,
                    onChanged: (_) => _syncDisplayName(),
                  ),
                  _label('Public Display name'),
                  CustomTextField(
                    controller: displayNameController,
                    hintText: '@first.last',
                    fillHeight: true,
                    onChanged: (_) => _displayNameEdited = true,
                  ),
                  _label('Gender', required: true),
                  _dropdownField<String>(
                    value: selectedGender.isEmpty ? null : selectedGender,
                    hint: 'Select Gender',
                    items: const ['Male', 'Female']
                        .map((g) =>
                            DropdownMenuItem<String>(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (v) => setState(() => selectedGender = v ?? ''),
                  ),
                  _label('Birthday', required: true),
                  Row(
                    children: [
                      Expanded(
                        child: _birthdayDropdown(
                          hint: 'Day',
                          value: selectedDay,
                          items: _days,
                          onChanged: (v) => setState(() => selectedDay = v),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: _birthdayDropdown(
                          hint: 'Month',
                          value: selectedMonth,
                          items: _months,
                          onChanged: (v) => setState(() => selectedMonth = v),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: _birthdayDropdown(
                          hint: 'Year',
                          value: selectedYear,
                          items: _years,
                          onChanged: (v) => setState(() => selectedYear = v),
                        ),
                      ),
                    ],
                  ),
                  _label('Email', required: true),
                  CustomTextField(
                    keyboardType: TextInputType.emailAddress,
                    controller: emailController,
                    hintText: 'Rahman@gmail.com',
                    fillHeight: true,
                    prifixicon: _prefixIcon(AppIcons.mailIcon),
                  ),
                  _label('Phone Number'),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        height: AppStyles.standardHeight,
                        decoration: _fieldDecoration,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            SizedBox(
                              height: AppStyles.standardHeight,
                              child: CountryCodePicker(
                                showFlag: true,
                                hideMainText: true,
                                showFlagDialog: true,
                                onChanged: (countryCode) {
                                  setState(() {
                                    selectedCountryCodes =
                                        countryCode.dialCode!;
                                    selectedCountryIso = countryCode.code!;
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
                              padding: EdgeInsets.only(right: 8.w),
                              child: _dropdownArrow,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: CustomTextField(
                          controller: phoneNumberController,
                          keyboardType: TextInputType.phone,
                          hintText: AppStrings.phoneNumberHintText,
                          fillHeight: true,
                          validator: (_) => null,
                          onChanged: _onPhoneNumberChanged,
                        ),
                      ),
                    ],
                  ),
                  // Country, State and City dropdowns.
                  CountryStateCityPicker(
                    countryRequired: true,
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
                  SizedBox(height: 10.h),
                  DottedBorderContainer(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(bottom: 8.h),
                            child: Text('Skill',
                                style: AppStyles.formLabel()),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Start Year',
                                        style: AppStyles.formLabel()),
                                    SizedBox(height: 8.h),
                                    Obx(() {
                                      final years =
                                          _authController.editOptionYears;
                                      return Container(
                                        height: AppStyles.standardHeight,
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 12.w),
                                        decoration: _fieldDecoration,
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            icon: SvgPicture.asset(
                                              AppIcons.downArrowIcon,
                                              colorFilter: ColorFilter.mode(
                                                AppColors.primaryColor,
                                                BlendMode.srcIn,
                                              ),
                                            ),
                                            isExpanded: true,
                                            style: _fieldTextStyle,
                                            value: _selectedStartYear,
                                            hint: Text(
                                              'Year',
                                              style: _fieldHintStyle,
                                            ),
                                            items: years
                                                .map((y) =>
                                                    DropdownMenuItem<String>(
                                                      value: y.toString(),
                                                      child:
                                                          Text(y.toString()),
                                                    ))
                                                .toList(),
                                            onChanged: years.isNotEmpty
                                                ? (v) => setState(() =>
                                                    _selectedStartYear = v)
                                                : null,
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                              SizedBox(width: 16.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Program',
                                        style: AppStyles.formLabel()),
                                    SizedBox(height: 8.h),
                                    Obx(() {
                                      final programs =
                                          _authController.editOptionPrograms;
                                      return Container(
                                        height: AppStyles.standardHeight,
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 12.w),
                                        decoration: _fieldDecoration,
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            icon: SvgPicture.asset(
                                              AppIcons.downArrowIcon,
                                              colorFilter: ColorFilter.mode(
                                                AppColors.primaryColor,
                                                BlendMode.srcIn,
                                              ),
                                            ),
                                            isExpanded: true,
                                            style: _fieldTextStyle,
                                            value: _selectedProgramId,
                                            hint: Text(
                                              'Program',
                                              style: _fieldHintStyle,
                                            ),
                                            items: programs
                                                .map((p) =>
                                                    DropdownMenuItem<String>(
                                                      value: p['id'],
                                                      child: Text(
                                                          p['name'] ?? ''),
                                                    ))
                                                .toList(),
                                            onChanged: programs.isNotEmpty
                                                ? (v) => setState(() =>
                                                    _selectedProgramId = v)
                                                : null,
                                          ),
                                        ),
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
                            child: CustomButton(
                              color: AppColors.buttonA47059,
                              borderColor: Colors.white,
                              onTap: () {
                                if (_selectedProgramId != null &&
                                    _selectedStartYear != null) {
                                  final programName = _authController
                                          .editOptionPrograms
                                          .firstWhere(
                                            (p) =>
                                                p['id'] == _selectedProgramId,
                                            orElse: () => {'name': ''},
                                          )['name'] ??
                                      '';
                                  final label =
                                      '$programName since $_selectedStartYear';
                                  if (!skills.contains(label)) {
                                    setState(() {
                                      skills.add(label);
                                      _selectedProgramId = null;
                                      _selectedStartYear = null;
                                    });
                                  }
                                } else {
                                  Get.snackbar(
                                    'Error',
                                    'Please select Start Year and Program',
                                    backgroundColor: Colors.red,
                                    colorText: Colors.white,
                                  );
                                }
                              },
                              text: 'Add',
                              textColor: Colors.white,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          Text('Added Skill',
                              style: AppStyles.formLabel()),
                          SizedBox(height: 8.h),
                          Container(
                            width: double.infinity,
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
                                    child: Text(
                                      'No skills added',
                                      style: AppStyles.fontSize14(
                                          color: AppColors.color414141),
                                    ),
                                  )
                                : Padding(
                                    padding: EdgeInsets.all(8.r),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: skills.map((skill) {
                                        return SkillRowWidget(
                                          leadingText: skill,
                                          editIconPath: AppIcons.editIcon,
                                          deleteIconPath: AppIcons.trashIcon,
                                          onEditTap: () {},
                                          onDeleteTap: () {
                                            setState(
                                                () => skills.remove(skill));
                                          },
                                        );
                                      }).toList(),
                                    ),
                                  ),
                          ),
                          SizedBox(height: 10.h),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DottedBorderContainer(
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CustomButton(
                            color: isIndependent
                                ? AppColors.buttonA47059
                                : AppColors.borderColor,
                            borderColor: isIndependent
                                ? AppColors.buttonA47059
                                : AppColors.borderColor,
                            onTap: () {
                              setState(() => isIndependent = !isIndependent);
                            },
                            text: isIndependent
                                ? 'Separate family account active'
                                : 'Active a separate family account',
                            textColor: AppColors.white,
                          ),
                          _label('User Name', required: isIndependent),
                          CustomTextField(
                            keyboardType: TextInputType.text,
                            controller: usernameController,
                            hintText: 'Type User Name',
                            fillHeight: true,
                            prifixicon: _prefixIcon(AppIcons.mailIcon),
                          ),
                          // User name / password are only needed for a
                          // separate family account (client comment 12-31).
                          _label('Password', required: isIndependent),
                          CustomTextField(
                            controller: passwordController,
                            hintText: AppStrings.setNewPassword,
                            isPassword: true,
                            fillHeight: true,
                            prifixicon: _prefixIcon(AppIcons.lockIcon),
                          ),
                          Padding(
                            padding: EdgeInsets.only(top: 4.h, bottom: 4.h),
                            child: Text(
                              'Password: 8+ chars with upper & lower case, a number, and a special character (@\$!%*?&).',
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: AppColors.color414141,
                              ),
                            ),
                          ),
                          _label('Confirm Password', required: isIndependent),
                          CustomTextField(
                            controller: confrimPasswordController,
                            hintText: AppStrings.confirmpasswords,
                            isPassword: true,
                            fillHeight: true,
                            prifixicon: _prefixIcon(AppIcons.lockIcon),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Obx(() => CustomButton(
                        color: AppColors.buttonA47059,
                        borderColor: AppColors.buttonA47059,
                        onTap: _familyController.isCreating.value
                            ? () {}
                            : () => _addFamilyMember(),
                        text: _familyController.isCreating.value
                            ? 'Creating...'
                            : 'Create Profile',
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

  // ── One look for every input on this form (same as Edit Account) ─────────

  TextStyle get _fieldTextStyle =>
      TextStyle(fontFamily: 'Poppins', fontSize: 13.sp, color: Colors.black);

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

  /// Field title; required fields get a red *.
  Widget _label(String text, {bool required = false}) {
    final style = AppStyles.formLabel();
    return Padding(
      padding: EdgeInsets.only(top: 12.h, bottom: 6.h),
      child: Text.rich(TextSpan(text: text, style: style, children: [
        if (required)
          TextSpan(text: ' *', style: style.copyWith(color: Colors.red)),
      ])),
    );
  }

  /// Public display name defaults to @first.last until the user types one.
  bool _displayNameEdited = false;
  void _syncDisplayName() {
    if (_displayNameEdited) return;
    final parts = [fullNameController.text.trim(), lastNameController.text.trim()]
        .where((e) => e.isNotEmpty)
        .toList();
    displayNameController.text = parts.isEmpty ? '' : '@${parts.join('.')}';
  }

  Widget _dropdownField<T>({
    required T? value,
    required String hint,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?>? onChanged,
    double? horizontalPadding,
  }) {
    return Container(
      height: AppStyles.standardHeight,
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

  Widget _birthdayDropdown({
    required String hint,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return _dropdownField<String>(
      value: (value != null && items.contains(value)) ? value : null,
      hint: hint,
      horizontalPadding: 12.w,
      items: items
          .map((e) => DropdownMenuItem<String>(value: e, child: Text(e)))
          .toList(),
      onChanged: onChanged,
    );
  }

  /// Field icon at the same 20px size as the other icons in the app.
  Widget _prefixIcon(String icon) {
    return Padding(
      padding: EdgeInsets.only(left: 14.w, right: 10.w),
      child: SvgPicture.asset(
        icon,
        width: 20.w,
        height: 20.w,
        fit: BoxFit.contain,
        colorFilter: ColorFilter.mode(AppColors.primaryColor, BlendMode.srcIn),
      ),
    );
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
                    onTap: _pickImageFromGallery,
                    child: Column(
                      children: [
                        Icon(Icons.image,
                            size: 50.w, color: AppColors.primaryColor),
                        const CustomText(text: 'Gallery'),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: _pickImageFromCamera,
                    child: Column(
                      children: [
                        Icon(Icons.camera_alt,
                            size: 50.w, color: AppColors.primaryColor),
                        const CustomText(text: 'Camera'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickImageFromGallery() async {
    final returnImage =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (returnImage == null) return;
    setState(() {
      selectedImage = File(returnImage.path);
      _image = File(returnImage.path).readAsBytesSync();
    });
    Get.back();
  }

  Future<void> _pickImageFromCamera() async {
    final returnImage =
        await ImagePicker().pickImage(source: ImageSource.camera);
    if (returnImage == null) return;
    setState(() {
      selectedImage = File(returnImage.path);
      _image = File(returnImage.path).readAsBytesSync();
    });
    Get.back();
  }

  Future<void> _addFamilyMember() async {
    if (familyId == null || familyId!.isEmpty) {
      Get.snackbar(
        'Family required',
        'No family found. Create a family group first, then add a member.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
      );
      return;
    }

    final firstName = fullNameController.text.trim();
    final lastName = lastNameController.text.trim();
    final email = emailController.text.trim();
    // Login user name: the User Name field, else the public display name
    // without "@"; when both are empty the server makes one (first.last).
    final typedUser = usernameController.text.trim();
    final displayUser = displayNameController.text
        .trim()
        .replaceFirst(RegExp(r'^@+'), '')
        .replaceAll(RegExp(r'\s+'), '');
    final username = typedUser.isNotEmpty ? typedUser : displayUser;
    final relationShip = _selectedRelationship;
    final password = passwordController.text.trim();
    final confirmPassword = confrimPasswordController.text.trim();

    final day = selectedDay ?? '';
    final month = selectedMonth ?? '';
    final year = selectedYear ?? '';

    // Some countries have no states (or cities) in the picker's data; the
    // server needs all three, so fall back to the next level up.
    final country = locationCountry.trim();
    final state = locationState.trim().isNotEmpty ? locationState.trim() : country;
    final city = locationCity.trim().isNotEmpty ? locationCity.trim() : state;

    // Name exactly which required (*) fields are still empty.
    final missing = <String>[
      if (relationShip == null) 'Relationship',
      if (firstName.isEmpty) 'First Name',
      if (lastName.isEmpty) 'Last Name',
      if (selectedGender.isEmpty) 'Gender',
      if (day.isEmpty || month.isEmpty || year.isEmpty) 'Birthday',
      if (email.isEmpty) 'Email',
      if (country.isEmpty) 'Country',
      if (isIndependent && typedUser.isEmpty) 'User Name',
      if (isIndependent && password.isEmpty) 'Password',
      if (isIndependent && confirmPassword.isEmpty) 'Confirm Password',
    ];
    if (missing.isNotEmpty) {
      Get.snackbar('Required fields', 'Please fill: ${missing.join(', ')}',
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    if (!GetUtils.isEmail(email)) {
      Get.snackbar('Error', 'Please enter a valid email address',
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    // A password typed without the separate account still has to be valid.
    final checkPassword = isIndependent || password.isNotEmpty || confirmPassword.isNotEmpty;
    if (checkPassword && password != confirmPassword) {
      Get.snackbar('Error', 'Passwords do not match',
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    if (checkPassword && !AppConstants.passwordValidator.hasMatch(password)) {
      Get.snackbar(
        'Invalid password',
        'Use 8+ characters with upper & lower case, a number, and a special character.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
      );
      return;
    }

    // API expects MALE / FEMALE
    final genderApi = selectedGender == 'Male' ? 'MALE' : 'FEMALE';

    // API expects YYYY-MM-DD
    final birthDate =
        '$year-${month.padLeft(2, '0')}-${day.padLeft(2, '0')}';

    final location = [city, state, country].join(', ');

    final success = await _familyController.addFamilyMember(
      familyId: familyId!,
      firstName: firstName,
      lastName: lastName,
      gender: genderApi,
      birthDate: birthDate,
      location: location,
      country: country,
      state: state,
      city: city,
      email: email,
      password: password.isNotEmpty ? password : null,
      username: username.length >= 3 ? username : null,
      relationShip: relationShip!,
      skills: skills,
      isIndependent: isIndependent,
      role: 'MEMBER',
    );

    if (success) {
      Get.back();
    }
  }
}
