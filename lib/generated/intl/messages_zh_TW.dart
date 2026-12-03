// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a zh_TW locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'zh_TW';

  static String m0(index) => "圖層 ${index}";

  static String m1(error) => "儲存失敗：${error}";

  static String m2(seconds) => "${seconds} 秒";

  static String m3(index) => "第 ${index} 張照片";

  static String m4(error) => "匯出失敗：${error}";

  static String m5(percent) => "匯出影片中 ${percent}%";

  static String m6(count) => "${count} 張";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "ageRestrictionMessage": MessageLookupByLibrary.simpleMessage(
      "您必須年滿 18 歲才能使用此功能",
    ),
    "ageRestrictionTitle": MessageLookupByLibrary.simpleMessage("年齡限制"),
    "albumPermissionRequired": MessageLookupByLibrary.simpleMessage(
      "需要相簿權限才能存檔",
    ),
    "appTitle": MessageLookupByLibrary.simpleMessage("PicGrids"),
    "borderColor": MessageLookupByLibrary.simpleMessage("顏色"),
    "borderNone": MessageLookupByLibrary.simpleMessage("無框線"),
    "borderSettings": MessageLookupByLibrary.simpleMessage("框線"),
    "borderThickness": MessageLookupByLibrary.simpleMessage("粗細"),
    "cancel": MessageLookupByLibrary.simpleMessage("取消"),
    "canvasAspectRatio": MessageLookupByLibrary.simpleMessage("畫布比例"),
    "clipCancelTooltip": MessageLookupByLibrary.simpleMessage("取消"),
    "clipDoneTooltip": MessageLookupByLibrary.simpleMessage("完成"),
    "clipLoadingImage": MessageLookupByLibrary.simpleMessage("載入圖片中..."),
    "clipResetTooltip": MessageLookupByLibrary.simpleMessage("重設裁切範圍"),
    "clipTitle": MessageLookupByLibrary.simpleMessage("裁剪圖片"),
    "delete": MessageLookupByLibrary.simpleMessage("刪除"),
    "done": MessageLookupByLibrary.simpleMessage("完成"),
    "editorAddImageObjectTooltip": MessageLookupByLibrary.simpleMessage(
      "新增圖片物件",
    ),
    "editorBackgroundSettingTooltip": MessageLookupByLibrary.simpleMessage(
      "背景設定",
    ),
    "editorBorderSettingsTooltip": MessageLookupByLibrary.simpleMessage("框線設定"),
    "editorCanvasBackgroundSetting": MessageLookupByLibrary.simpleMessage(
      "畫布背景設定",
    ),
    "editorCropTooltip": MessageLookupByLibrary.simpleMessage("裁剪"),
    "editorDeleteTooltip": MessageLookupByLibrary.simpleMessage("刪除"),
    "editorDiscardAndLeave": MessageLookupByLibrary.simpleMessage("放棄並返回"),
    "editorDiscardMessage": MessageLookupByLibrary.simpleMessage(
      "返回後目前的拼貼內容不會保留，需要重新編輯。",
    ),
    "editorDiscardTitle": MessageLookupByLibrary.simpleMessage("放棄目前的編輯？"),
    "editorKeepEditing": MessageLookupByLibrary.simpleMessage("繼續編輯"),
    "editorLayerListTooltip": MessageLookupByLibrary.simpleMessage("圖層列表"),
    "editorLayoutSettingsTooltip": MessageLookupByLibrary.simpleMessage("更換排版"),
    "editorOrPickSolidColor": MessageLookupByLibrary.simpleMessage("或選擇單色背景："),
    "editorPhotoSelectionRequired": MessageLookupByLibrary.simpleMessage(
      "請從首頁選擇 2～12 張照片。",
    ),
    "editorPickBackgroundImage": MessageLookupByLibrary.simpleMessage(
      "從相片庫選擇底圖圖片",
    ),
    "editorReselectMessage": MessageLookupByLibrary.simpleMessage(
      "重新選擇後，目前的拼貼排版與編輯內容會被清除。",
    ),
    "editorReselectPhotos": MessageLookupByLibrary.simpleMessage("重新選擇"),
    "editorReselectTitle": MessageLookupByLibrary.simpleMessage("重新選擇照片？"),
    "editorSaveToAlbumTooltip": MessageLookupByLibrary.simpleMessage("儲存至相簿"),
    "editorTitle": MessageLookupByLibrary.simpleMessage("編輯"),
    "error": MessageLookupByLibrary.simpleMessage("錯誤"),
    "exportedHistoryCategoryEmpty": MessageLookupByLibrary.simpleMessage(
      "此分類尚無匯出紀錄",
    ),
    "exportedHistoryDeleteMessage": MessageLookupByLibrary.simpleMessage(
      "將刪除此筆本機編輯紀錄（不會刪除已儲存到相簿的作品）。",
    ),
    "exportedHistoryDeleteTitle": MessageLookupByLibrary.simpleMessage(
      "刪除匯出紀錄？",
    ),
    "exportedHistoryFilterAll": MessageLookupByLibrary.simpleMessage("全部"),
    "exportedHistoryTitle": MessageLookupByLibrary.simpleMessage("已匯出紀錄"),
    "exportedHistoryTypeCollage": MessageLookupByLibrary.simpleMessage("拼貼"),
    "exportedHistoryTypeVideo": MessageLookupByLibrary.simpleMessage("影片"),
    "homeBlankCanvas": MessageLookupByLibrary.simpleMessage("空白底圖"),
    "homeCreateVideo": MessageLookupByLibrary.simpleMessage("製作影片"),
    "homePickPhoto": MessageLookupByLibrary.simpleMessage("選擇照片"),
    "homeSettingsTooltip": MessageLookupByLibrary.simpleMessage("設定"),
    "homeTagline": MessageLookupByLibrary.simpleMessage("開始選擇照片來做拼貼或剪貼"),
    "imageProcessingFailed": MessageLookupByLibrary.simpleMessage("圖片處理失敗"),
    "imageSavedToAlbum": MessageLookupByLibrary.simpleMessage("圖片已儲存至相簿"),
    "layerItem": m0,
    "layerListEmpty": MessageLookupByLibrary.simpleMessage("目前沒有疊加物件"),
    "layerListTitle": MessageLookupByLibrary.simpleMessage("圖層列表（拖曳排序）"),
    "layoutMainBottom": MessageLookupByLibrary.simpleMessage("主圖置下"),
    "layoutMainLeft": MessageLookupByLibrary.simpleMessage("主圖置左"),
    "layoutMainRight": MessageLookupByLibrary.simpleMessage("主圖置右"),
    "layoutMainTop": MessageLookupByLibrary.simpleMessage("主圖置上"),
    "layoutSettings": MessageLookupByLibrary.simpleMessage("選擇排版"),
    "layoutTranspose": MessageLookupByLibrary.simpleMessage("切換網格方向"),
    "ok": MessageLookupByLibrary.simpleMessage("確定"),
    "permissionError": MessageLookupByLibrary.simpleMessage("權限錯誤"),
    "pickerAdd": MessageLookupByLibrary.simpleMessage("加入"),
    "pickerLoadFailed": MessageLookupByLibrary.simpleMessage("部分照片無法載入，請重新選擇。"),
    "pickerMinimumHint": MessageLookupByLibrary.simpleMessage("請選擇 2～12 張照片"),
    "pickerOpenSettings": MessageLookupByLibrary.simpleMessage("開啟設定"),
    "pickerTitle": MessageLookupByLibrary.simpleMessage("選擇照片"),
    "purchaseFailed": MessageLookupByLibrary.simpleMessage("購買失敗，請稍後再試。"),
    "reset": MessageLookupByLibrary.simpleMessage("重設"),
    "save": MessageLookupByLibrary.simpleMessage("儲存"),
    "saveFailed": m1,
    "settingContactUs": MessageLookupByLibrary.simpleMessage("聯絡我們"),
    "settingOneTimePurchaseForever": MessageLookupByLibrary.simpleMessage(
      "一次購買，永久去除",
    ),
    "settingPrivacyPolicyAndTerms": MessageLookupByLibrary.simpleMessage(
      "隱私權政策與使用條款",
    ),
    "settingRemoveAds": MessageLookupByLibrary.simpleMessage("去除廣告"),
    "settingSectionAbout": MessageLookupByLibrary.simpleMessage("關於"),
    "settingSectionPurchase": MessageLookupByLibrary.simpleMessage("購買"),
    "settingTitle": MessageLookupByLibrary.simpleMessage("設定"),
    "settingUnlocked": MessageLookupByLibrary.simpleMessage("已解鎖"),
    "settingVersion": MessageLookupByLibrary.simpleMessage("版本"),
    "shapeCircle": MessageLookupByLibrary.simpleMessage("圓形"),
    "shapeHeart": MessageLookupByLibrary.simpleMessage("愛心"),
    "shapeRectangle": MessageLookupByLibrary.simpleMessage("矩形"),
    "shapeRoundedRectangle": MessageLookupByLibrary.simpleMessage("圓角"),
    "shapeStar": MessageLookupByLibrary.simpleMessage("星形"),
    "subscriptionActive": MessageLookupByLibrary.simpleMessage("去廣告訂閱已啟用"),
    "subscriptionAndroidOnly": MessageLookupByLibrary.simpleMessage(
      "目前裝置不支援訂閱。",
    ),
    "subscriptionBenefitNoAds": MessageLookupByLibrary.simpleMessage("移除所有廣告"),
    "subscriptionBenefitUninterrupted": MessageLookupByLibrary.simpleMessage(
      "不受干擾地使用所有拼貼功能",
    ),
    "subscriptionButton": MessageLookupByLibrary.simpleMessage("立即訂閱"),
    "subscriptionDescription": MessageLookupByLibrary.simpleMessage(
      "您的訂閱是對我們最大的支持，讓我們更有動力持續改善 PicGrids，帶來更好的創作體驗。",
    ),
    "subscriptionEntrySubtitle": MessageLookupByLibrary.simpleMessage(
      "訂閱後移除所有廣告",
    ),
    "subscriptionHeadline": MessageLookupByLibrary.simpleMessage(
      "享受無廣告的 PicGrid",
    ),
    "subscriptionPerMonth": MessageLookupByLibrary.simpleMessage("/ 月"),
    "subscriptionPlanPreparing": MessageLookupByLibrary.simpleMessage(
      "訂閱方案準備中",
    ),
    "subscriptionProductUnavailable": MessageLookupByLibrary.simpleMessage(
      "找不到訂閱方案，請確認商品已在商店啟用，且測試帳號具備購買資格。",
    ),
    "subscriptionPurchaseCanceled": MessageLookupByLibrary.simpleMessage(
      "已取消購買。",
    ),
    "subscriptionPurchasePending": MessageLookupByLibrary.simpleMessage(
      "交易正在處理中…",
    ),
    "subscriptionPurchaseSuccess": MessageLookupByLibrary.simpleMessage(
      "訂閱成功，廣告已移除。",
    ),
    "subscriptionRenewalNotice": MessageLookupByLibrary.simpleMessage(
      "訂閱期間為 1 個月。價格與訂閱週期將以商店顯示資訊為準。自動續訂方案可隨時至商店帳號設定取消。",
    ),
    "subscriptionRestore": MessageLookupByLibrary.simpleMessage("恢復購買"),
    "subscriptionRestoreFailed": MessageLookupByLibrary.simpleMessage(
      "無法恢復購買，請稍後再試。",
    ),
    "subscriptionRestoreFinished": MessageLookupByLibrary.simpleMessage(
      "恢復購買檢查完成。",
    ),
    "subscriptionRestoring": MessageLookupByLibrary.simpleMessage("正在恢復購買…"),
    "subscriptionStoreUnavailable": MessageLookupByLibrary.simpleMessage(
      "目前無法連線至商店。",
    ),
    "subscriptionTitle": MessageLookupByLibrary.simpleMessage("去廣告訂閱"),
    "success": MessageLookupByLibrary.simpleMessage("成功"),
    "videoAnimBottomToTop": MessageLookupByLibrary.simpleMessage("下→上飛入"),
    "videoAnimLeftToRight": MessageLookupByLibrary.simpleMessage("左→右飛入"),
    "videoAnimNone": MessageLookupByLibrary.simpleMessage("無動畫"),
    "videoAnimRightToLeft": MessageLookupByLibrary.simpleMessage("右→左飛入"),
    "videoAnimTopToBottom": MessageLookupByLibrary.simpleMessage("上→下飛入"),
    "videoAnimZoomIn": MessageLookupByLibrary.simpleMessage("放大淡入"),
    "videoAnimZoomOut": MessageLookupByLibrary.simpleMessage("縮小淡入"),
    "videoChangeMusic": MessageLookupByLibrary.simpleMessage("更換"),
    "videoClipAnimationLabel": MessageLookupByLibrary.simpleMessage("動畫效果"),
    "videoClipDurationLabel": MessageLookupByLibrary.simpleMessage("顯示時間"),
    "videoClipDurationSeconds": m2,
    "videoClipIndexTitle": m3,
    "videoClipSpeedLabel": MessageLookupByLibrary.simpleMessage("動畫速度"),
    "videoDiscardMessage": MessageLookupByLibrary.simpleMessage(
      "返回後目前的時間軸與動畫設定不會保留。",
    ),
    "videoDiscardTitle": MessageLookupByLibrary.simpleMessage("放棄目前的影片？"),
    "videoEditClipButton": MessageLookupByLibrary.simpleMessage("調整此張"),
    "videoEditorTitle": MessageLookupByLibrary.simpleMessage("照片動畫"),
    "videoExportFailed": m4,
    "videoExportProgress": m5,
    "videoExportTooltip": MessageLookupByLibrary.simpleMessage("匯出影片"),
    "videoExporting": MessageLookupByLibrary.simpleMessage("正在匯出影片..."),
    "videoHistoryDeleteMessage": MessageLookupByLibrary.simpleMessage(
      "將刪除此筆本機編輯紀錄（不會刪除已儲存到相簿的影片）。",
    ),
    "videoHistoryDeleteTitle": MessageLookupByLibrary.simpleMessage("刪除影片紀錄？"),
    "videoHistoryPhotoCount": m6,
    "videoHistoryTitle": MessageLookupByLibrary.simpleMessage("已匯出影片紀錄"),
    "videoImportMusic": MessageLookupByLibrary.simpleMessage("匯入音樂"),
    "videoMusicDrmProtected": MessageLookupByLibrary.simpleMessage(
      "此歌曲受版權保護（如 Apple Music 串流曲目），無法匯出至影片，請改用本機音檔或從影片提取聲音。",
    ),
    "videoMusicFromFiles": MessageLookupByLibrary.simpleMessage("從檔案選擇"),
    "videoMusicFromFilesSubtitle": MessageLookupByLibrary.simpleMessage(
      "支援 MP3、M4A、WAV 等音訊檔案",
    ),
    "videoMusicFromLibrary": MessageLookupByLibrary.simpleMessage("從音樂庫選擇"),
    "videoMusicFromLibrarySubtitle": MessageLookupByLibrary.simpleMessage(
      "挑選已同步到本機的歌曲（不含受版權保護的串流曲目）",
    ),
    "videoMusicFromVideo": MessageLookupByLibrary.simpleMessage("從相簿影片提取聲音"),
    "videoMusicFromVideoSubtitle": MessageLookupByLibrary.simpleMessage(
      "挑選一段手機影片，只擷取其中的音訊作為配樂",
    ),
    "videoMusicImporting": MessageLookupByLibrary.simpleMessage("正在處理音訊..."),
    "videoMusicLoadFailed": MessageLookupByLibrary.simpleMessage(
      "無法讀取此音訊檔案，請改選 MP3、M4A 或 WAV 格式。",
    ),
    "videoMusicNoAudioTrack": MessageLookupByLibrary.simpleMessage(
      "所選影片沒有聲音軌道，請選擇其他有聲音的影片。",
    ),
    "videoMusicSourceTitle": MessageLookupByLibrary.simpleMessage("選擇音樂來源"),
    "videoMusicTooltip": MessageLookupByLibrary.simpleMessage("背景音樂"),
    "videoRandomizeTooltip": MessageLookupByLibrary.simpleMessage("隨機動畫"),
    "videoRemoveMusic": MessageLookupByLibrary.simpleMessage("移除音樂"),
    "videoReselectMessage": MessageLookupByLibrary.simpleMessage(
      "重新選擇後，目前的時間軸與隨機動畫會重新產生。",
    ),
    "videoReselectTitle": MessageLookupByLibrary.simpleMessage("重新選擇照片？"),
    "videoSavedToAlbum": MessageLookupByLibrary.simpleMessage("影片已儲存至相簿"),
    "videoSpeedFast": MessageLookupByLibrary.simpleMessage("快"),
    "videoSpeedNormal": MessageLookupByLibrary.simpleMessage("適中"),
    "videoSpeedSlow": MessageLookupByLibrary.simpleMessage("慢"),
    "videoTimelineEditHint": MessageLookupByLibrary.simpleMessage(
      "再次點擊選中照片可個別調整動畫與秒數",
    ),
    "videoTimelineTitle": MessageLookupByLibrary.simpleMessage("時間軸"),
  };
}
