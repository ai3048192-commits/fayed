import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The single icon set used by FAYED: Lucide outline, stroke width 2.
/// Widgets reference icons only through this class so the set stays consistent.
abstract final class AppIcons {
  static const IconData heartHandshake = LucideIcons.heartHandshake;
  static const IconData pill = LucideIcons.pill;
  static const IconData search = LucideIcons.search;
  static const IconData mapPin = LucideIcons.mapPin;
  static const IconData bell = LucideIcons.bell;
  static const IconData user = LucideIcons.userRound;
  static const IconData users = LucideIcons.users;
  static const IconData shieldCheck = LucideIcons.shieldCheck;
  static const IconData packageCheck = LucideIcons.packageCheck;
  static const IconData calendar = LucideIcons.calendarDays;
  static const IconData settings = LucideIcons.settings;
  static const IconData clock = LucideIcons.clock;
  static const IconData success = LucideIcons.circleCheck;
  static const IconData check = LucideIcons.check;
  static const IconData alert = LucideIcons.circleAlert;
  static const IconData error = LucideIcons.circleX;
  static const IconData home = LucideIcons.house;
  static const IconData inbox = LucideIcons.inbox;
  static const IconData history = LucideIcons.history;
  static const IconData dashboard = LucideIcons.layoutDashboard;
  static const IconData tasks = LucideIcons.listTodo;
  static const IconData file = LucideIcons.fileText;
  static const IconData camera = LucideIcons.camera;
  static const IconData upload = LucideIcons.upload;
  static const IconData offline = LucideIcons.wifiOff;
  static const IconData doctor = LucideIcons.stethoscope;
  static const IconData logout = LucideIcons.logOut;
  /// "Forward" chevron for the current reading direction (points left in RTL).
  static IconData forward(BuildContext context) => Directionality.of(context) == TextDirection.rtl
      ? LucideIcons.chevronLeft
      : LucideIcons.chevronRight;

  /// "Back" chevron for the current reading direction (points right in RTL).
  static IconData back(BuildContext context) => Directionality.of(context) == TextDirection.rtl
      ? LucideIcons.chevronRight
      : LucideIcons.chevronLeft;
  static const IconData language = LucideIcons.languages;
  static const IconData dark = LucideIcons.moonStar;
  static const IconData light = LucideIcons.sun;
  static const IconData support = LucideIcons.lifeBuoy;
  static const IconData info = LucideIcons.info;
  static const IconData flag = LucideIcons.flag;
  static const IconData eye = LucideIcons.eye;
  static const IconData eyeOff = LucideIcons.eyeOff;
  static const IconData phone = LucideIcons.phone;
  static const IconData lock = LucideIcons.lock;
  static const IconData mail = LucideIcons.mail;
  static const IconData close = LucideIcons.x;
  static const IconData add = LucideIcons.plus;
  static const IconData remove = LucideIcons.minus;
  static const IconData building = LucideIcons.building2;
  static const IconData pending = LucideIcons.hourglass;
  static const IconData sparkles = LucideIcons.sparkles;
  static const IconData verified = LucideIcons.badgeCheck;
  static const IconData message = LucideIcons.messageSquareText;
  static const IconData help = LucideIcons.circleQuestionMark;
  static const IconData book = LucideIcons.bookOpen;
  static const IconData map = LucideIcons.map;
  static const IconData globe = LucideIcons.globe;
  static const IconData whatsapp = LucideIcons.messageCircle;
  static const IconData ban = LucideIcons.ban;
  static const IconData edit = LucideIcons.pencil;
  static const IconData trash = LucideIcons.trash2;
  static const IconData image = LucideIcons.imagePlus;
  static const IconData volume = LucideIcons.volume2;
  static const IconData login = LucideIcons.logIn;
  static const IconData navigation = LucideIcons.navigation;
  static const IconData lightbulb = LucideIcons.lightbulb;
  static const IconData facebook = LucideIcons.thumbsUp;
  static const IconData menu = LucideIcons.layoutGrid;
  static const IconData award = LucideIcons.award;
  static const IconData bellRing = LucideIcons.bellRing;
  static const IconData calendarClock = LucideIcons.calendarClock;
  static const IconData hourglass = LucideIcons.hourglass;
  static const IconData scan = LucideIcons.scanLine;
  static const IconData qr = LucideIcons.qrCode;
  static const IconData target = LucideIcons.target;
  static const IconData listChecks = LucideIcons.listChecks;
  static const IconData share = LucideIcons.share2;
  static const IconData copy = LucideIcons.copy;
  static const IconData gift = LucideIcons.gift;
  static const IconData coins = LucideIcons.coins;
  static const IconData thermometer = LucideIcons.thermometerSnowflake;
  static const IconData package = LucideIcons.package;
  static const IconData packageX = LucideIcons.packageX;
  static const IconData scissors = LucideIcons.scissors;
  static const IconData list = LucideIcons.list;
  static const IconData locate = LucideIcons.locateFixed;
  static const IconData megaphone = LucideIcons.megaphone;
  static const IconData download = LucideIcons.download;
  static const IconData wrench = LucideIcons.wrench;
  static const IconData keyboard = LucideIcons.keyboard;
  static const IconData flashlight = LucideIcons.flashlight;
  static const IconData textSize = LucideIcons.aLargeSmall;
}
