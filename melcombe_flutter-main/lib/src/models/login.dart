import 'dart:convert';

import 'package:melcombe/src/models/user_profile_model.dart';

class LoginModel {
  String? accessToken;
  String? refreshToken;
  String? tokenType;
  int? userId;
  String? role;
  String? fullName;
  String? pic;
  bool? updatedPassword;
  bool? isActive;
  String? profileStatus;
  String? fcmToken;
  Verification? verification;
  String? onboardingStep;

  LoginModel({
    this.accessToken,
    this.refreshToken,
    this.tokenType,
    this.userId,
    this.role,
    this.fullName,
    this.pic,
    this.updatedPassword,
    this.isActive,
    this.profileStatus,
    this.fcmToken,
    this.verification,
    this.onboardingStep,
  });

  bool get isAllVerified {
    return verification?.allVerified ?? false;
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'token_type': tokenType,
      'user_id': userId,
      'role': role,
      'full_name': fullName,
      'pic': pic,
      'updated_password': updatedPassword,
      'is_active': isActive,
      'profile_status': profileStatus,
      'fcm_token': fcmToken,
      'verification': verification?.toJson(),
      'onboarding_step': onboardingStep,
    };
  }

  factory LoginModel.fromMap(Map<String, dynamic> map) {
    return LoginModel(
      accessToken:
          map['access_token'] != null ? map['access_token'] as String : null,
      refreshToken:
          map['refresh_token'] != null ? map['refresh_token'] as String : null,
      tokenType: map['token_type'] != null ? map['token_type'] as String : null,
      userId: map['user_id'] != null ? map['user_id'] as int : null,
      role: map['role'] != null ? map['role'] as String : null,
      fullName: map['full_name'] != null ? map['full_name'] as String : null,
      pic: map['pic'] != null ? map['pic'] as String : null,
      updatedPassword:
          map['updated_password'] != null
              ? map['updated_password'] as bool
              : null,
      isActive: map['is_active'] != null ? map['is_active'] as bool : null,
      profileStatus:
          map['profile_status'] != null
              ? map['profile_status'] as String
              : null,
      fcmToken: map['fcm_token'] != null ? map['fcm_token'] as String : null,
      verification:
          map['verification'] != null
              ? Verification.fromJson(
                map['verification'] as Map<String, dynamic>,
              )
              : null,
      onboardingStep:
          map['onboarding_step'] != null
              ? map['onboarding_step'] as String
              : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory LoginModel.fromJson(String source) =>
      LoginModel.fromMap(json.decode(source) as Map<String, dynamic>);

  LoginModel copyWith({
    String? accessToken,
    String? refreshToken,
    String? tokenType,
    int? userId,
    String? role,
    String? fullName,
    String? pic,
    bool? updatedPassword,
    bool? isActive,
    String? profileStatus,
    String? fcmToken,
    String? onboardingStep,
  }) {
    return LoginModel(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      tokenType: tokenType ?? this.tokenType,
      userId: userId ?? this.userId,
      role: role ?? this.role,
      fullName: fullName ?? this.fullName,
      pic: pic ?? this.pic,
      updatedPassword: updatedPassword ?? this.updatedPassword,
      isActive: isActive ?? this.isActive,
      profileStatus: profileStatus ?? this.profileStatus,
      fcmToken: fcmToken ?? this.fcmToken,
      onboardingStep: onboardingStep ?? this.onboardingStep,
    );
  }

  @override
  String toString() {
    return 'LoginModel(accessToken: $accessToken, refreshToken: $refreshToken, tokenType: $tokenType, userId: $userId, role: $role, fullName: $fullName, pic: $pic, updatedPassword: $updatedPassword, isActive: $isActive, profileStatus: $profileStatus, fcmToken: $fcmToken, onboardingStep: $onboardingStep)';
  }
}
