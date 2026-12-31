import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/app_icons.dart';
import 'package:event_sharing/utils/style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/country.dart';
import '../models/city_state.dart';
import '../models/city.dart';
import '../services/geo_data_service.dart';

/// Cascading Country -> State -> City picker built on [GeoDataService].
class CountryStateCityPicker extends StatefulWidget {
  final void Function(Country? country, CityState? state, City? city)?
      onChanged;
  final String? initialCountry;
  final String? initialState;
  final String? initialCity;

  /// Show a red * after "Country" (a required field on that form).
  final bool countryRequired;

  const CountryStateCityPicker({
    super.key,
    this.onChanged,
    this.initialCountry,
    this.initialState,
    this.initialCity,
    this.countryRequired = false,
  });

  @override
  State<CountryStateCityPicker> createState() =>
      _CountryStateCityPickerState();
}

class _CountryStateCityPickerState extends State<CountryStateCityPicker> {
  final _geo = GeoDataService.instance;

  List<Country> _countries = [];
  List<CityState> _states = [];
  List<City> _cities = [];

  Country? _selectedCountry;
  CityState? _selectedState;
  City? _selectedCity;

  bool _loadingCountries = true;
  bool _loadingStates = false;
  bool _loadingCities = false;

  @override
  void initState() {
    super.initState();
    _loadCountries();
  }

  /// Common short names saved on profiles vs. the full names in the bundled
  /// list (e.g. "United States" vs "United States of America").
  static const Map<String, String> _countryAliases = {
    'united states': 'united states of america',
    'usa': 'united states of america',
    'us': 'united states of america',
    'america': 'united states of america',
    'united kingdom': 'united kingdom of great britain and northern ireland',
    'uk': 'united kingdom of great britain and northern ireland',
    'great britain': 'united kingdom of great britain and northern ireland',
    'south korea': 'republic of korea',
    'korea': 'republic of korea',
    'north korea': 'the democratic people‘s republic of korea',
    'taiwan': 'taiwan(china)',
  };

  /// Exact name first, then a known alias, then the closest (shortest) name
  /// that contains the text. Never just the first partial match: that picked
  /// "United States Virgin Islands" for "United States".
  T? _bestMatch<T>(List<T> items, String? name, String Function(T) nameOf,
      {Map<String, String> aliases = const {}}) {
    if (name == null || name.trim().isEmpty) return null;
    final target = name.trim().toLowerCase();
    for (final item in items) {
      if (nameOf(item).toLowerCase() == target) return item;
    }
    final alias = aliases[target];
    if (alias != null) {
      for (final item in items) {
        if (nameOf(item).toLowerCase() == alias) return item;
      }
    }
    T? best;
    for (final item in items) {
      final n = nameOf(item).toLowerCase();
      if (!n.contains(target)) continue;
      if (best == null || n.length < nameOf(best).length) best = item;
    }
    return best;
  }

  Country? _matchCountry(List<Country> countries, String? name) =>
      _bestMatch<Country>(countries, name, (c) => c.name,
          aliases: _countryAliases);

  CityState? _matchState(List<CityState> states, String? name) =>
      _bestMatch<CityState>(states, name, (s) => s.name);

  City? _matchCity(List<City> cities, String? name) =>
      _bestMatch<City>(cities, name, (c) => c.name);

  Future<void> _loadCountries() async {
    final countries = await _geo.getCountries();
    if (!mounted) return;

    final matchedCountry = _matchCountry(countries, widget.initialCountry);
    setState(() {
      _countries = countries;
      _selectedCountry = matchedCountry;
      _loadingCountries = false;
    });

    if (matchedCountry != null) {
      await _loadStatesFor(matchedCountry, selectInitial: true);
    }
  }

  Future<void> _loadStatesFor(Country country,
      {bool selectInitial = false}) async {
    setState(() => _loadingStates = true);
    final states = await _geo.getStatesByCountry(country.id);
    if (!mounted) return;

    final matchedState =
        selectInitial ? _matchState(states, widget.initialState) : null;
    setState(() {
      _states = states;
      _selectedState = matchedState;
      _cities = [];
      _selectedCity = null;
      _loadingStates = false;
    });

    if (matchedState != null) {
      await _loadCitiesFor(matchedState, selectInitial: true);
    }

    widget.onChanged?.call(_selectedCountry, _selectedState, _selectedCity);
  }

  Future<void> _loadCitiesFor(CityState state,
      {bool selectInitial = false}) async {
    setState(() => _loadingCities = true);
    final cities = await _geo.getCitiesByState(state.id);
    if (!mounted) return;

    final matchedCity =
        selectInitial ? _matchCity(cities, widget.initialCity) : null;
    setState(() {
      _cities = cities;
      _selectedCity = matchedCity;
      _loadingCities = false;
    });
    widget.onChanged?.call(_selectedCountry, _selectedState, _selectedCity);
  }

  Future<void> _onCountryChanged(Country? country) async {
    setState(() {
      _selectedCountry = country;
      _selectedState = null;
      _selectedCity = null;
      _states = [];
      _cities = [];
    });
    widget.onChanged?.call(_selectedCountry, _selectedState, _selectedCity);
    if (country != null) {
      await _loadStatesFor(country);
    }
  }

  Future<void> _onStateChanged(CityState? state) async {
    setState(() {
      _selectedState = state;
      _selectedCity = null;
      _cities = [];
    });
    widget.onChanged?.call(_selectedCountry, _selectedState, _selectedCity);
    if (state != null) {
      await _loadCitiesFor(state);
    }
  }

  void _onCityChanged(City? city) {
    setState(() => _selectedCity = city);
    widget.onChanged?.call(_selectedCountry, _selectedState, _selectedCity);
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingCountries) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fieldLabel('Country', required: widget.countryRequired),
        _box(DropdownButtonFormField<Country>(
          key: ValueKey('country-${_selectedCountry?.id}'),
          initialValue: _selectedCountry,
          decoration: _fieldDecoration(),
          style: _valueTextStyle(context),
          icon: _arrow(),
          iconSize: 16.w,
          isExpanded: true,
          hint: Text('Select country', style: _hintTextStyle(context)),
          items: _countries
              .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
              .toList(),
          onChanged: _onCountryChanged,
        )),
        _fieldLabel('State'),
        if (_loadingStates)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          )
        else
          _box(DropdownButtonFormField<CityState>(
            key: ValueKey(
                'state-${_selectedCountry?.id}-${_selectedState?.id}'),
            initialValue: _selectedState,
            decoration: _fieldDecoration(),
            style: _valueTextStyle(context),
            icon: _arrow(),
            iconSize: 16.w,
            isExpanded: true,
            hint: Text(
              _selectedCountry == null
                  ? 'Select country first'
                  : (_states.isEmpty ? 'No states available' : 'Select state'),
              style: _hintTextStyle(context),
            ),
            items: _states
                .map((s) => DropdownMenuItem(value: s, child: Text(s.name)))
                .toList(),
            onChanged: (_selectedCountry == null || _states.isEmpty)
                ? null
                : _onStateChanged,
          )),
        _fieldLabel('City'),
        if (_loadingCities)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          )
        else
          _box(DropdownButtonFormField<City>(
            key: ValueKey('city-${_selectedState?.id}-${_selectedCity?.id}'),
            initialValue: _selectedCity,
            decoration: _fieldDecoration(),
            style: _valueTextStyle(context),
            icon: _arrow(),
            iconSize: 16.w,
            isExpanded: true,
            hint: Text(
              _selectedState == null
                  ? 'Select state first'
                  : (_cities.isEmpty ? 'No cities available' : 'Select city'),
              style: _hintTextStyle(context),
            ),
            items: _cities
                .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                .toList(),
            onChanged: (_selectedState == null || _cities.isEmpty)
                ? null
                : _onCityChanged,
          )),
      ],
    );
  }

  // ── Styling ────────────────────────────────────────────────────────────────
  // These dropdowns sit between CustomTextField inputs on the profile forms,
  // so they use the same fill, border, radius and label treatment: a bold
  // label above the field rather than a floating Material label.

  Widget _fieldLabel(String text, {bool required = false}) {
    // Same spacing as the other labels on the edit profile form.
    final style = AppStyles.fontSize16(fontWeight: FontWeight.w600);
    return Padding(
      padding: EdgeInsets.only(top: 12.h, bottom: 6.h),
      child: Text.rich(
        TextSpan(text: text, style: style, children: [
          if (required)
            TextSpan(text: ' *', style: style.copyWith(color: Colors.red)),
        ]),
      ),
    );
  }

  // Same font, size and colours as CustomTextField. The theme font is set
  // explicitly because a dropdown does not inherit it the way a text field does.
  TextStyle _valueTextStyle(BuildContext context) {
    return TextStyle(
      fontFamily: Theme.of(context).textTheme.bodyLarge?.fontFamily,
      fontSize: 13.sp,
      color: Colors.black,
    );
  }

  TextStyle _hintTextStyle(BuildContext context) {
    return TextStyle(
      fontFamily: 'Poppins',
      fontSize: 13.sp,
      color: AppColors.hintColor,
    );
  }

  Widget _arrow() {
    return SvgPicture.asset(
      AppIcons.downArrowIcon,
      width: 16.w,
      height: 16.w,
      colorFilter: ColorFilter.mode(AppColors.primaryColor, BlendMode.srcIn),
    );
  }


  // The box (fill, border, height) is drawn by _box so these dropdowns are
  // exactly as tall as the text fields on the form; the field has no border.
  InputDecoration _fieldDecoration() {
    return InputDecoration(
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 0),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      errorBorder: InputBorder.none,
    );
  }

  Widget _box(Widget child) {
    return Container(
      height: AppStyles.standardHeight,
      alignment: Alignment.center,
      padding: EdgeInsets.only(right: 16.w),
      decoration: BoxDecoration(
        color: AppColors.fillColor,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(width: 1.w, color: AppColors.primaryColor),
      ),
      child: child,
    );
  }

}
