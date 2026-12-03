// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a zh_CN locale. All the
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
  String get localeName => 'zh_CN';

  static String m0(index) => "图层 ${index}";

  static String m1(error) => "保存失败：${error}";

  static String m2(seconds) => "${seconds} 秒";

  static String m3(index) => "第 ${index} 张照片";

  static String m4(error) => "导出失败：${error}";

  static String m5(percent) => "导出视频中 ${percent}%";

  static String m6(count) => "${count} 张";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "ageRestrictionMessage": MessageLookupByLibrary.simpleMessage(
      "您必须年满 18 岁才能使用此功能",
    ),
    "ageRestrictionTitle": MessageLookupByLibrary.simpleMessage("年龄限制"),
    "albumPermissionRequired": MessageLookupByLibrary.simpleMessage(
      "需要相册权限才能保存",
    ),
    "appTitle": MessageLookupByLibrary.simpleMessage("PicGrids"),
    "borderColor": MessageLookupByLibrary.simpleMessage("颜色"),
    "borderNone": MessageLookupByLibrary.simpleMessage("无边框"),
    "borderSettings": MessageLookupByLibrary.simpleMessage("边框"),
    "borderThickness": MessageLookupByLibrary.simpleMessage("粗细"),
    "cancel": MessageLookupByLibrary.simpleMessage("取消"),
    "canvasAspectRatio": MessageLookupByLibrary.simpleMessage("画布比例"),
    "clipCancelTooltip": MessageLookupByLibrary.simpleMessage("取消"),
    "clipDoneTooltip": MessageLookupByLibrary.simpleMessage("完成"),
    "clipLoadingImage": MessageLookupByLibrary.simpleMessage("加载图片中..."),
    "clipResetTooltip": MessageLookupByLibrary.simpleMessage("重置裁剪范围"),
    "clipTitle": MessageLookupByLibrary.simpleMessage("裁剪图片"),
    "delete": MessageLookupByLibrary.simpleMessage("删除"),
    "done": MessageLookupByLibrary.simpleMessage("完成"),
    "editorAddImageObjectTooltip": MessageLookupByLibrary.simpleMessage(
      "新增图片对象",
    ),
    "editorBackgroundSettingTooltip": MessageLookupByLibrary.simpleMessage(
      "背景设定",
    ),
    "editorBorderSettingsTooltip": MessageLookupByLibrary.simpleMessage("边框设置"),
    "editorCanvasBackgroundSetting": MessageLookupByLibrary.simpleMessage(
      "画布背景设定",
    ),
    "editorCropTooltip": MessageLookupByLibrary.simpleMessage("裁剪"),
    "editorDeleteTooltip": MessageLookupByLibrary.simpleMessage("删除"),
    "editorDiscardAndLeave": MessageLookupByLibrary.simpleMessage("放弃并返回"),
    "editorDiscardMessage": MessageLookupByLibrary.simpleMessage(
      "返回后当前的拼贴内容不会保留，需要重新编辑。",
    ),
    "editorDiscardTitle": MessageLookupByLibrary.simpleMessage("放弃当前编辑？"),
    "editorKeepEditing": MessageLookupByLibrary.simpleMessage("继续编辑"),
    "editorLayerListTooltip": MessageLookupByLibrary.simpleMessage("图层列表"),
    "editorLayoutSettingsTooltip": MessageLookupByLibrary.simpleMessage("更换排版"),
    "editorOrPickSolidColor": MessageLookupByLibrary.simpleMessage("或选择单色背景："),
    "editorPhotoSelectionRequired": MessageLookupByLibrary.simpleMessage(
      "请从首页选择 2～12 张照片。",
    ),
    "editorPickBackgroundImage": MessageLookupByLibrary.simpleMessage(
      "从相册选择底图图片",
    ),
    "editorReselectMessage": MessageLookupByLibrary.simpleMessage(
      "重新选择后，当前的拼贴排版与编辑内容会被清除。",
    ),
    "editorReselectPhotos": MessageLookupByLibrary.simpleMessage("重新选择"),
    "editorReselectTitle": MessageLookupByLibrary.simpleMessage("重新选择照片？"),
    "editorSaveToAlbumTooltip": MessageLookupByLibrary.simpleMessage("保存至相册"),
    "editorTitle": MessageLookupByLibrary.simpleMessage("编辑"),
    "error": MessageLookupByLibrary.simpleMessage("错误"),
    "exportedHistoryCategoryEmpty": MessageLookupByLibrary.simpleMessage(
      "此分类暂无导出记录",
    ),
    "exportedHistoryDeleteMessage": MessageLookupByLibrary.simpleMessage(
      "将删除此条本地编辑记录（不会删除已保存到相册的作品）。",
    ),
    "exportedHistoryDeleteTitle": MessageLookupByLibrary.simpleMessage(
      "删除导出记录？",
    ),
    "exportedHistoryFilterAll": MessageLookupByLibrary.simpleMessage("全部"),
    "exportedHistoryTitle": MessageLookupByLibrary.simpleMessage("已导出记录"),
    "exportedHistoryTypeCollage": MessageLookupByLibrary.simpleMessage("拼图"),
    "exportedHistoryTypeVideo": MessageLookupByLibrary.simpleMessage("视频"),
    "homeBlankCanvas": MessageLookupByLibrary.simpleMessage("空白底图"),
    "homeCreateVideo": MessageLookupByLibrary.simpleMessage("制作视频"),
    "homePickPhoto": MessageLookupByLibrary.simpleMessage("选择照片"),
    "homeSettingsTooltip": MessageLookupByLibrary.simpleMessage("设置"),
    "homeTagline": MessageLookupByLibrary.simpleMessage("开始选择照片来做拼贴或剪贴"),
    "imageProcessingFailed": MessageLookupByLibrary.simpleMessage("图片处理失败"),
    "imageSavedToAlbum": MessageLookupByLibrary.simpleMessage("图片已保存至相册"),
    "layerItem": m0,
    "layerListEmpty": MessageLookupByLibrary.simpleMessage("目前没有叠加对象"),
    "layerListTitle": MessageLookupByLibrary.simpleMessage("图层列表（拖动排序）"),
    "layoutMainBottom": MessageLookupByLibrary.simpleMessage("主图置下"),
    "layoutMainLeft": MessageLookupByLibrary.simpleMessage("主图置左"),
    "layoutMainRight": MessageLookupByLibrary.simpleMessage("主图置右"),
    "layoutMainTop": MessageLookupByLibrary.simpleMessage("主图置上"),
    "layoutSettings": MessageLookupByLibrary.simpleMessage("选择排版"),
    "layoutTranspose": MessageLookupByLibrary.simpleMessage("切换网格方向"),
    "ok": MessageLookupByLibrary.simpleMessage("确定"),
    "permissionError": MessageLookupByLibrary.simpleMessage("权限错误"),
    "pickerAdd": MessageLookupByLibrary.simpleMessage("加入"),
    "pickerLoadFailed": MessageLookupByLibrary.simpleMessage("部分照片无法加载，请重新选择。"),
    "pickerMinimumHint": MessageLookupByLibrary.simpleMessage("请选择 2～12 张照片"),
    "pickerOpenSettings": MessageLookupByLibrary.simpleMessage("打开设置"),
    "pickerTitle": MessageLookupByLibrary.simpleMessage("选择照片"),
    "purchaseFailed": MessageLookupByLibrary.simpleMessage("购买失败，请稍后再试。"),
    "reset": MessageLookupByLibrary.simpleMessage("重置"),
    "save": MessageLookupByLibrary.simpleMessage("保存"),
    "saveFailed": m1,
    "settingContactUs": MessageLookupByLibrary.simpleMessage("联系我们"),
    "settingOneTimePurchaseForever": MessageLookupByLibrary.simpleMessage(
      "一次购买，永久去除",
    ),
    "settingPrivacyPolicyAndTerms": MessageLookupByLibrary.simpleMessage(
      "隐私政策与使用条款",
    ),
    "settingRemoveAds": MessageLookupByLibrary.simpleMessage("去除广告"),
    "settingSectionAbout": MessageLookupByLibrary.simpleMessage("关于"),
    "settingSectionPurchase": MessageLookupByLibrary.simpleMessage("购买"),
    "settingTitle": MessageLookupByLibrary.simpleMessage("设置"),
    "settingUnlocked": MessageLookupByLibrary.simpleMessage("已解锁"),
    "settingVersion": MessageLookupByLibrary.simpleMessage("版本"),
    "shapeCircle": MessageLookupByLibrary.simpleMessage("圆形"),
    "shapeHeart": MessageLookupByLibrary.simpleMessage("爱心"),
    "shapeRectangle": MessageLookupByLibrary.simpleMessage("矩形"),
    "shapeRoundedRectangle": MessageLookupByLibrary.simpleMessage("圆角"),
    "shapeStar": MessageLookupByLibrary.simpleMessage("星形"),
    "subscriptionActive": MessageLookupByLibrary.simpleMessage("去广告订阅已启用"),
    "subscriptionAndroidOnly": MessageLookupByLibrary.simpleMessage(
      "目前设备不支持订阅。",
    ),
    "subscriptionBenefitNoAds": MessageLookupByLibrary.simpleMessage("移除所有广告"),
    "subscriptionBenefitUninterrupted": MessageLookupByLibrary.simpleMessage(
      "不受干扰地使用所有拼贴功能",
    ),
    "subscriptionButton": MessageLookupByLibrary.simpleMessage("立即订阅"),
    "subscriptionDescription": MessageLookupByLibrary.simpleMessage(
      "您的订阅是对我们最大的支持，让我们更有动力持续改善 PicGrids，带来更好的创作体验。",
    ),
    "subscriptionEntrySubtitle": MessageLookupByLibrary.simpleMessage(
      "订阅后移除所有广告",
    ),
    "subscriptionHeadline": MessageLookupByLibrary.simpleMessage(
      "享受无广告的 PicGrid",
    ),
    "subscriptionPerMonth": MessageLookupByLibrary.simpleMessage("/ 月"),
    "subscriptionPlanPreparing": MessageLookupByLibrary.simpleMessage(
      "订阅方案准备中",
    ),
    "subscriptionProductUnavailable": MessageLookupByLibrary.simpleMessage(
      "找不到订阅方案，请确认商品已在商店启用，且测试账号具备购买资格。",
    ),
    "subscriptionPurchaseCanceled": MessageLookupByLibrary.simpleMessage(
      "已取消购买。",
    ),
    "subscriptionPurchasePending": MessageLookupByLibrary.simpleMessage(
      "交易正在处理中…",
    ),
    "subscriptionPurchaseSuccess": MessageLookupByLibrary.simpleMessage(
      "订阅成功，广告已移除。",
    ),
    "subscriptionRenewalNotice": MessageLookupByLibrary.simpleMessage(
      "订阅期间为 1 个月。价格与订阅周期将以商店显示信息为准。自动续订方案可随时至商店账号设置取消。",
    ),
    "subscriptionRestore": MessageLookupByLibrary.simpleMessage("恢复购买"),
    "subscriptionRestoreFailed": MessageLookupByLibrary.simpleMessage(
      "无法恢复购买，请稍后再试。",
    ),
    "subscriptionRestoreFinished": MessageLookupByLibrary.simpleMessage(
      "恢复购买检查完成。",
    ),
    "subscriptionRestoring": MessageLookupByLibrary.simpleMessage("正在恢复购买…"),
    "subscriptionStoreUnavailable": MessageLookupByLibrary.simpleMessage(
      "目前无法连接至商店。",
    ),
    "subscriptionTitle": MessageLookupByLibrary.simpleMessage("去广告订阅"),
    "success": MessageLookupByLibrary.simpleMessage("成功"),
    "videoAnimBottomToTop": MessageLookupByLibrary.simpleMessage("下→上飞入"),
    "videoAnimLeftToRight": MessageLookupByLibrary.simpleMessage("左→右飞入"),
    "videoAnimNone": MessageLookupByLibrary.simpleMessage("无动画"),
    "videoAnimRightToLeft": MessageLookupByLibrary.simpleMessage("右→左飞入"),
    "videoAnimTopToBottom": MessageLookupByLibrary.simpleMessage("上→下飞入"),
    "videoAnimZoomIn": MessageLookupByLibrary.simpleMessage("放大淡入"),
    "videoAnimZoomOut": MessageLookupByLibrary.simpleMessage("缩小淡入"),
    "videoChangeMusic": MessageLookupByLibrary.simpleMessage("更换"),
    "videoClipAnimationLabel": MessageLookupByLibrary.simpleMessage("动画效果"),
    "videoClipDurationLabel": MessageLookupByLibrary.simpleMessage("显示时间"),
    "videoClipDurationSeconds": m2,
    "videoClipIndexTitle": m3,
    "videoClipSpeedLabel": MessageLookupByLibrary.simpleMessage("动画速度"),
    "videoDiscardMessage": MessageLookupByLibrary.simpleMessage(
      "返回后当前的时间轴与动画设置不会保留。",
    ),
    "videoDiscardTitle": MessageLookupByLibrary.simpleMessage("放弃当前的视频？"),
    "videoEditClipButton": MessageLookupByLibrary.simpleMessage("调整此张"),
    "videoEditorTitle": MessageLookupByLibrary.simpleMessage("照片动画"),
    "videoExportFailed": m4,
    "videoExportProgress": m5,
    "videoExportTooltip": MessageLookupByLibrary.simpleMessage("导出视频"),
    "videoExporting": MessageLookupByLibrary.simpleMessage("正在导出视频..."),
    "videoHistoryDeleteMessage": MessageLookupByLibrary.simpleMessage(
      "将删除此条本地编辑记录（不会删除已保存到相册的视频）。",
    ),
    "videoHistoryDeleteTitle": MessageLookupByLibrary.simpleMessage("删除视频记录？"),
    "videoHistoryPhotoCount": m6,
    "videoHistoryTitle": MessageLookupByLibrary.simpleMessage("已导出视频记录"),
    "videoImportMusic": MessageLookupByLibrary.simpleMessage("导入音乐"),
    "videoMusicDrmProtected": MessageLookupByLibrary.simpleMessage(
      "此歌曲受版权保护（如 Apple Music 流媒体曲目），无法导出至视频，请改用本地音频或从视频提取声音。",
    ),
    "videoMusicFromFiles": MessageLookupByLibrary.simpleMessage("从文件选择"),
    "videoMusicFromFilesSubtitle": MessageLookupByLibrary.simpleMessage(
      "支持 MP3、M4A、WAV 等音频文件",
    ),
    "videoMusicFromLibrary": MessageLookupByLibrary.simpleMessage("从音乐库选择"),
    "videoMusicFromLibrarySubtitle": MessageLookupByLibrary.simpleMessage(
      "选择已同步到本地的歌曲（不含受版权保护的流媒体曲目）",
    ),
    "videoMusicFromVideo": MessageLookupByLibrary.simpleMessage("从相册视频提取声音"),
    "videoMusicFromVideoSubtitle": MessageLookupByLibrary.simpleMessage(
      "选择一段手机视频，仅提取其中的音频作为配乐",
    ),
    "videoMusicImporting": MessageLookupByLibrary.simpleMessage("正在处理音频..."),
    "videoMusicLoadFailed": MessageLookupByLibrary.simpleMessage(
      "无法读取此音频文件，请改选 MP3、M4A 或 WAV 格式。",
    ),
    "videoMusicNoAudioTrack": MessageLookupByLibrary.simpleMessage(
      "所选视频没有声音轨道，请选择其他有声音的视频。",
    ),
    "videoMusicSourceTitle": MessageLookupByLibrary.simpleMessage("选择音乐来源"),
    "videoMusicTooltip": MessageLookupByLibrary.simpleMessage("背景音乐"),
    "videoRandomizeTooltip": MessageLookupByLibrary.simpleMessage("随机动画"),
    "videoRemoveMusic": MessageLookupByLibrary.simpleMessage("移除音乐"),
    "videoReselectMessage": MessageLookupByLibrary.simpleMessage(
      "重新选择后，当前的时间轴与随机动画会重新生成。",
    ),
    "videoReselectTitle": MessageLookupByLibrary.simpleMessage("重新选择照片？"),
    "videoSavedToAlbum": MessageLookupByLibrary.simpleMessage("视频已保存至相册"),
    "videoSpeedFast": MessageLookupByLibrary.simpleMessage("快"),
    "videoSpeedNormal": MessageLookupByLibrary.simpleMessage("适中"),
    "videoSpeedSlow": MessageLookupByLibrary.simpleMessage("慢"),
    "videoTimelineEditHint": MessageLookupByLibrary.simpleMessage(
      "再次点击选中照片可单独调整动画与时长",
    ),
    "videoTimelineTitle": MessageLookupByLibrary.simpleMessage("时间轴"),
  };
}
