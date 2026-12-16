import '../models/classflow_models.dart';

class AppL10n {
  final AppLanguage lang;

  const AppL10n(this.lang);

  bool get isEn => lang == AppLanguage.en;

  String t(String ru, String en) => isEn ? en : ru;

  String weekdayShort(WeekdayKey k) {
    if (!isEn) {
      return switch (k) {
        WeekdayKey.mon => 'Пн',
        WeekdayKey.tue => 'Вт',
        WeekdayKey.wed => 'Ср',
        WeekdayKey.thu => 'Чт',
        WeekdayKey.fri => 'Пт',
        WeekdayKey.sat => 'Сб',
      };
    }
    return switch (k) {
      WeekdayKey.mon => 'Mon',
      WeekdayKey.tue => 'Tue',
      WeekdayKey.wed => 'Wed',
      WeekdayKey.thu => 'Thu',
      WeekdayKey.fri => 'Fri',
      WeekdayKey.sat => 'Sat',
    };
  }

  String weekdayFull(WeekdayKey k) {
    if (!isEn) {
      return switch (k) {
        WeekdayKey.mon => 'Понедельник',
        WeekdayKey.tue => 'Вторник',
        WeekdayKey.wed => 'Среда',
        WeekdayKey.thu => 'Четверг',
        WeekdayKey.fri => 'Пятница',
        WeekdayKey.sat => 'Суббота',
      };
    }
    return switch (k) {
      WeekdayKey.mon => 'Monday',
      WeekdayKey.tue => 'Tuesday',
      WeekdayKey.wed => 'Wednesday',
      WeekdayKey.thu => 'Thursday',
      WeekdayKey.fri => 'Friday',
      WeekdayKey.sat => 'Saturday',
    };
  }
}

extension AppSettingsL10n on AppSettings {
  AppL10n get l10n => AppL10n(language);
}
