class ApiEndpoints {
  // Config
  static const String appConfig = '/config/app';

  // Auth & Profile
  static const String registerStart = '/auth/register/start';
  static const String registerComplete = '/auth/register/complete';
  static const String login = '/auth/login';
  static const String loginComplete = '/auth/login/complete';
  static const String loginBiometric = '/auth/login/biometric';
  static const String refreshToken = '/auth/token/refresh';
  static const String logout = '/auth/logout';
  static const String forgotPassword = '/auth/password/forgot';
  static const String resetPassword = '/auth/password/reset';
  static const String changePassword = '/auth/password/change';
  static const String challenges = '/auth/challenges';
  static const String me = '/me';
  static const String securityPin = '/me/security/pin';

  // eKYC
  static const String ekycUpload = '/ekyc/upload';
  static const String ekycVerify = '/ekyc/verify';
  static const String ekycStatus = '/ekyc/status';
  static const String ekycSessions = '/ekyc/sessions';
  static const String ekycMe = '/ekyc/me';
  static String ekycImage(String id, String slot) => '/ekyc/$id/images/$slot';
  static String ekycSubmit(String id) => '/ekyc/$id/submit';
  static String ekycProfile(String id) => '/ekyc/$id';

  // Wallet & Transactions
  static const String wallet = '/wallet';
  static const String recipientLookup = '/recipients/lookup';
  static const String transferPreview = '/transfers/preview';
  static const String transfers = '/transfers';
  static const String topupPreview = '/topups/preview';
  static const String topups = '/topups';
  static const String withdrawalPreview = '/withdrawals/preview';
  static const String withdrawals = '/withdrawals';
  static const String transactions = '/transactions';

  // Bank Links
  static const String banks = '/banks';
  static const String bankLinks = '/bank-links';

  // Expense (EXP-01..04)
  static const String expenseStats = '/expense/stats';
  static const String expenseLimits = '/expense/limits';
  static const String expenseLimitPreview = '/expense/limits/preview';
  static const String expenseCategories = '/expense/categories';
  static String expenseLimitDetail(String id) => '/expense/limits/$id';
  static String transactionCategory(String txnId) => '/transactions/$txnId/category';

  // Savings
  static const String savingsProducts = '/savings/products';
  static const String termDeposits = '/savings/term-deposits';
  static const String termDepositsPreview = '/savings/term-deposits/preview';
  static String termDepositDetail(String id) => '/savings/term-deposits/$id';
  static String termDepositSettlePreview(String id) => '/savings/term-deposits/$id/settle/preview';
  static String termDepositSettle(String id) => '/savings/term-deposits/$id/settle';
  static const String tailoc = '/savings/tailoc';
  static const String tailocDeposit = '/savings/tailoc/deposit';
  static const String tailocWithdraw = '/savings/tailoc/withdraw';
  static const String tailocInterestHistory = '/savings/tailoc/interest-history';

  // Group Funds (GRP-01..06, BR-21..23)
  static const String groupFunds = '/group-funds';
  static const String groupFundInvitations = '/group-funds/invitations';
  static String groupFundDetail(String id) => '/group-funds/$id';
  static String groupFundInvite(String id) => '/group-funds/$id/invite';
  static String groupFundRespondInvitation(String id) => '/group-funds/invitations/$id/respond';
  static String groupFundContribute(String id) => '/group-funds/$id/contribute';
  static String groupFundWithdraw(String id) => '/group-funds/$id/withdraw';
  static String groupFundLeave(String id) => '/group-funds/$id/leave';
  static String groupFundRemoveMember(String id, String memberUserId) => '/group-funds/$id/members/$memberUserId';
  static String groupFundDissolve(String id) => '/group-funds/$id/dissolve';
  static String groupFundActivities(String id) => '/group-funds/$id/activities';

  // BNPL
  static const String bnplRegister = '/bnpl/register';
  static const String bnplProfile = '/bnpl/profile';
  static const String bnplServices = '/bnpl/services';
  static const String bnplPay = '/bnpl/pay';
  static const String bnplRepaymentsQuote = '/bnpl/repayments/quote';
  static const String bnplRepayments = '/bnpl/repayments';
  static const String bnplDebts = '/bnpl/debts';
  static const String bnplHistory = '/bnpl/history';

  // Notifications
  static const String notifications = '/notifications';
  static const String notificationsUnreadCount = '/notifications/unread-count';
  static String notificationRead(String id) => '/notifications/$id/read';
  static const String notificationsReadAll = '/notifications/read-all';
}

