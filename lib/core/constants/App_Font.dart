import 'package:flutter/material.dart';

class FontFamily {
  static const String poppinsBold = "Poppins-Bold";
  static const String poppinsSemiBold = "Poppins-SemiBold";
  static const String poppinsMedium = "Poppins-Medium";
  static const String poppinsRegular = "Poppins-Regular";
  static const String poppinsLight = "Poppins-Light";
  static const String poppinsExtraBold = "Poppins-ExtraBold";
  static const String poppinsBlack = "Poppins-Black";
  static const String poppinsItalic = "Poppins-Italic";

  static const String elMessiriBold = "ElMessiri-Bold";
  static const String cinzelDecorativeBold = "CinzelDecorative-Bold";

  static String interFor(FontWeight? weight) {
    final value = weight?.value ?? FontWeight.w400.value;
    if (value >= FontWeight.w800.value) return poppinsBold;
    if (value >= FontWeight.w700.value) return poppinsBold;
    if (value >= FontWeight.w600.value) return poppinsSemiBold;
    if (value >= FontWeight.w500.value) return poppinsMedium;
    if (value <= FontWeight.w300.value) return poppinsLight;
    return poppinsRegular;
  }
}
