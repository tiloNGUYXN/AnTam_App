// ignore_for_file: constant_identifier_names

abstract class Routes {
  // Auth & System
  static const String ONBOARDING = '/onboarding';
  static const String LOGIN = '/login';
  static const String REGISTER = '/register';
  static const String FORGOT_PASSWORD = '/forgot-password';

  // CARER MODULE (Ứng dụng cho Con cái)
  static const String CARER_MAIN = '/carer-main'; // Layout chính chứa BottomNav
  static const String CARER_DASHBOARD = '/carer-dashboard';
  static const String CARER_HEALTH_ANALYSIS = '/carer-health-analysis';
  static const String CARER_MEDICATION_HISTORY = '/carer-medication-history';
  static const String CARER_SAFE_ZONE = '/carer-safe-zone';
  static const String CARER_SOS_MAP = '/carer-sos-map';
  static const String CARER_APPOINTMENT = '/carer-appointment';

  // ELDER MODULE (Ứng dụng cho Cha mẹ)
  static const String ELDER_MAIN = '/elder-main';
  static const String ELDER_VITALS_INPUT = '/elder-vitals-input';
  static const String ELDER_HEALTH_REPORT = '/elder-health-report';
  static const String ELDER_QR_DISPLAY = '/elder-qr-display';
  static const String ELDER_MED_REMINDER = '/elder-med-reminder';

  // ADMIN MODULE
  static const String ADMIN_DASHBOARD = '/admin-dashboard';

  // SHARED (AI & Media)
  static const String AI_CAMERA = '/ai-camera';
  static const String AI_CHATBOT = '/ai-chatbot';
  static const String FAMILY_PHOTOS = '/family-photos';
  static const String QR_SCANNER = '/qr-scanner';
}
