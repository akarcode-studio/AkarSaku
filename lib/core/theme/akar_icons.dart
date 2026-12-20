import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

/// Pemetaan semua ikon aplikasi ke satu tempat.
/// Gunakan `AkarIcons.xxx` di seluruh codebase — jangan import `Icons.*` langsung.
abstract final class AkarIcons {
  // ── Navigation & Shell ──────────────────────────────────────────────────────
  static const IconData home = HugeIcons.strokeRoundedHome01;
  static const IconData wallet = HugeIcons.strokeRoundedWallet01;
  static const IconData commitments = HugeIcons.strokeRoundedInvoice01;
  static const IconData insights = HugeIcons.strokeRoundedChartLineData01;
  static const IconData profile = HugeIcons.strokeRoundedUser01;
  static const IconData settings = HugeIcons.strokeRoundedSettings01;

  // ── Actions ─────────────────────────────────────────────────────────────────
  static const IconData add = HugeIcons.strokeRoundedAdd01;
  static const IconData edit = HugeIcons.strokeRoundedEdit01;
  static const IconData delete = HugeIcons.strokeRoundedDelete01;
  static const IconData close = HugeIcons.strokeRoundedCancel01;
  static const IconData check = HugeIcons.strokeRoundedCheckmarkCircle01;
  static const IconData save = HugeIcons.strokeRoundedFloppyDisk;
  static const IconData search = HugeIcons.strokeRoundedSearch01;
  static const IconData filter = HugeIcons.strokeRoundedFilterHorizontal;
  static const IconData more = HugeIcons.strokeRoundedMoreHorizontal;
  static const IconData share = HugeIcons.strokeRoundedShare01;
  static const IconData download = HugeIcons.strokeRoundedDownload01;
  static const IconData upload = HugeIcons.strokeRoundedUpload01;
  static const IconData refresh = HugeIcons.strokeRoundedRefresh;
  static const IconData undo = HugeIcons.strokeRoundedUndo;
  static const IconData copy = HugeIcons.strokeRoundedCopy01;
  static const IconData scan = HugeIcons.strokeRoundedScan;

  // ── Arrows & Chevrons ────────────────────────────────────────────────────────
  static const IconData chevronRight = HugeIcons.strokeRoundedArrowRight01;
  static const IconData chevronLeft = HugeIcons.strokeRoundedArrowLeft01;
  static const IconData chevronUp = HugeIcons.strokeRoundedArrowUp01;
  static const IconData chevronDown = HugeIcons.strokeRoundedArrowDown01;
  static const IconData arrowSwap = HugeIcons.strokeRoundedExchangeHorizontal;
  static const IconData arrowIncome = HugeIcons.strokeRoundedArrowUpRight01;
  static const IconData arrowExpense = HugeIcons.strokeRoundedArrowDownLeft01;
  static const IconData arrowTrend = HugeIcons.strokeRoundedTrendingUp;

  // ── Finance ──────────────────────────────────────────────────────────────────
  static const IconData money = HugeIcons.strokeRoundedMoney01;
  static const IconData bankCard = HugeIcons.strokeRoundedCreditCard01;
  static const IconData bankTransfer = HugeIcons.strokeRoundedBankSelection;
  static const IconData income = HugeIcons.strokeRoundedCoins01;
  static const IconData savings = HugeIcons.strokeRoundedPiggyBank01;
  static const IconData investment = HugeIcons.strokeRoundedStockMarket;
  static const IconData budget = HugeIcons.strokeRoundedBudget01;
  static const IconData receipt = HugeIcons.strokeRoundedReceipt01;
  static const IconData invoice = HugeIcons.strokeRoundedInvoice01;
  static const IconData payday = HugeIcons.strokeRoundedCalendar01;
  static const IconData splitBill = HugeIcons.strokeRoundedDivide01;
  static const IconData loan = HugeIcons.strokeRoundedCoins02;
  static const IconData subscription = HugeIcons.strokeRoundedRepeat01;

  // ── Status & Info ────────────────────────────────────────────────────────────
  static const IconData verified = HugeIcons.strokeRoundedCheckmarkBadge01;
  static const IconData warning = HugeIcons.strokeRoundedAlertCircle;
  static const IconData error = HugeIcons.strokeRoundedAlertDiamond;
  static const IconData info = HugeIcons.strokeRoundedInformationCircle;
  static const IconData lock = HugeIcons.strokeRoundedLock01;
  static const IconData unlock = HugeIcons.strokeRoundedUnlock01;
  static const IconData fingerprint = HugeIcons.strokeRoundedFingerprint01;
  static const IconData shield = HugeIcons.strokeRoundedShield01;
  static const IconData online = HugeIcons.strokeRoundedWifi01;
  static const IconData offline = HugeIcons.strokeRoundedWifiDisconnected01;
  static const IconData cloud = HugeIcons.strokeRoundedCloudUpload;
  static const IconData cloudSync = HugeIcons.strokeRoundedCloudSavingDone01;

  // ── UI Controls ──────────────────────────────────────────────────────────────
  static const IconData eye = HugeIcons.strokeRoundedView;
  static const IconData eyeOff = HugeIcons.strokeRoundedViewOff;
  static const IconData darkMode = HugeIcons.strokeRoundedMoon01;
  static const IconData lightMode = HugeIcons.strokeRoundedSun01;
  static const IconData palette = HugeIcons.strokeRoundedPaintBrush01;
  static const IconData notification = HugeIcons.strokeRoundedNotification01;
  static const IconData notificationOff =
      HugeIcons.strokeRoundedNotificationOff01;
  static const IconData calendar = HugeIcons.strokeRoundedCalendar01;
  static const IconData clock = HugeIcons.strokeRoundedClock01;
  static const IconData history = HugeIcons.strokeRoundedClockRewind;
  static const IconData attach = HugeIcons.strokeRoundedAttachment01;
  static const IconData photo = HugeIcons.strokeRoundedImage01;
  static const IconData camera = HugeIcons.strokeRoundedCamera01;
  static const IconData pdf = HugeIcons.strokeRoundedPdf01;
  static const IconData import = HugeIcons.strokeRoundedFileImport;
  static const IconData logout = HugeIcons.strokeRoundedLogout01;
  static const IconData reset = HugeIcons.strokeRoundedRestartCircle;
  static const IconData about = HugeIcons.strokeRoundedInformationCircle;
  static const IconData changelog = HugeIcons.strokeRoundedTaskList01;
  static const IconData support = HugeIcons.strokeRoundedCustomerSupport01;
  static const IconData language = HugeIcons.strokeRoundedLanguageCircle;
  static const IconData theme = HugeIcons.strokeRoundedPaintBrush02;

  // ── Categories ───────────────────────────────────────────────────────────────
  static const IconData catFood = HugeIcons.strokeRoundedForkKnife01;
  static const IconData catCafe = HugeIcons.strokeRoundedCoffee01;
  static const IconData catGrocery = HugeIcons.strokeRoundedShoppingCart01;
  static const IconData catShopping = HugeIcons.strokeRoundedShoppingBag01;
  static const IconData catTransport = HugeIcons.strokeRoundedCar01;
  static const IconData catFuel = HugeIcons.strokeRoundedGasStation;
  static const IconData catHealth = HugeIcons.strokeRoundedHospital01;
  static const IconData catBeauty = HugeIcons.strokeRoundedSparkles;
  static const IconData catEducation = HugeIcons.strokeRoundedGraduationScroll;
  static const IconData catEntertainment = HugeIcons.strokeRoundedMovieScene;
  static const IconData catTravel = HugeIcons.strokeRoundedAirplane01;
  static const IconData catHome = HugeIcons.strokeRoundedHome01;
  static const IconData catUtility = HugeIcons.strokeRoundedWifi01;
  static const IconData catPet = HugeIcons.strokeRoundedPet;
  static const IconData catCharity = HugeIcons.strokeRoundedHeart01;
  static const IconData catFamily = HugeIcons.strokeRoundedFamilyConvention;
  static const IconData catSpa = HugeIcons.strokeRoundedSparkles;
  static const IconData catGift = HugeIcons.strokeRoundedGift01;
  static const IconData catSell = HugeIcons.strokeRoundedTag01;
  static const IconData catReward = HugeIcons.strokeRoundedGift01;
  static const IconData catMisc = HugeIcons.strokeRoundedMoreHorizontal;

  // ── Fallback / Material untuk ikon tanpa padanan Hugeicons ───────────────────
  static const IconData directions = Icons.directions_car_rounded;
}
