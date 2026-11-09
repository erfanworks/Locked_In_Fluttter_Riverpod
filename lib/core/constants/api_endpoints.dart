class ApiEndpoints {
  static const String baseUrl = 'http://13.62.231.71:5006/api/v1';
  static const String login = '/auth/login';
  static const String register = '/user';
  static const String verifyEmail = '/auth/verify-email';
  static const String resendOtp = '/auth/resend-otp';
  static const String forgotPassword = '/auth/forget-password';
  static const String profile = '/user/profile';
  static const String changePassword = '/auth/change-password';
  static const String resetPassword = '/auth/reset-password';
  static const String plan = '/plan';
  static const String disclaimer = '/disclaimer';
  static const String subscriptionStripe = '/subscription/stripe';
  static const String subscriptionHistory = '/subscription/subscription-history';
  static const String allNotification = '/notification'; //GET
  static const String readAllNotification = '/notification'; //PATCH
  static const String readSingleNotification = '/notification'; //PATCH
  static const String sendNotification = '/notification/send-notifications'; //POST
  static const String createContact = '/contact'; //POST
  static const String editContact = '/contact'; //PATCH
  static const String deleteContact = '/contact'; //DEL
  static const String getAllContacts = '/contact'; //DEL
  static const String requestForOtp = '/contact/otp-request'; //POST
  static const String contactVerifyOtp = '/contact/verify-otp'; //POST
  static const String lockApp = '/lock-app'; //POST
  static const String subscriptionDemo = '/subscription/demo'; //POST
}


// local server- http://10.10.26.164:5006/api/v1
// live server- http://13.62.231.71:5006/api/v1