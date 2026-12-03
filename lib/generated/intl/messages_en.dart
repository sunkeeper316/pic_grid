// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a en locale. All the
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
  String get localeName => 'en';

  static String m0(index) => "Layer ${index}";

  static String m1(error) => "Save failed: ${error}";

  static String m2(seconds) => "${seconds}s";

  static String m3(index) => "Photo ${index}";

  static String m4(error) => "Export failed: ${error}";

  static String m5(percent) => "Exporting video ${percent}%";

  static String m6(count) => "${count} photos";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "ageRestrictionMessage": MessageLookupByLibrary.simpleMessage(
      "You must be at least 18 years old to use this feature",
    ),
    "ageRestrictionTitle": MessageLookupByLibrary.simpleMessage(
      "Age restriction",
    ),
    "albumPermissionRequired": MessageLookupByLibrary.simpleMessage(
      "Album permission required to save",
    ),
    "appTitle": MessageLookupByLibrary.simpleMessage("PicGrids"),
    "borderColor": MessageLookupByLibrary.simpleMessage("Color"),
    "borderNone": MessageLookupByLibrary.simpleMessage("None"),
    "borderSettings": MessageLookupByLibrary.simpleMessage("Border"),
    "borderThickness": MessageLookupByLibrary.simpleMessage("Thickness"),
    "cancel": MessageLookupByLibrary.simpleMessage("Cancel"),
    "canvasAspectRatio": MessageLookupByLibrary.simpleMessage(
      "Canvas aspect ratio",
    ),
    "clipCancelTooltip": MessageLookupByLibrary.simpleMessage("Cancel"),
    "clipDoneTooltip": MessageLookupByLibrary.simpleMessage("Done"),
    "clipLoadingImage": MessageLookupByLibrary.simpleMessage(
      "Loading image...",
    ),
    "clipResetTooltip": MessageLookupByLibrary.simpleMessage("Reset crop area"),
    "clipTitle": MessageLookupByLibrary.simpleMessage("Crop image"),
    "delete": MessageLookupByLibrary.simpleMessage("Delete"),
    "done": MessageLookupByLibrary.simpleMessage("Done"),
    "editorAddImageObjectTooltip": MessageLookupByLibrary.simpleMessage(
      "Add image object",
    ),
    "editorBackgroundSettingTooltip": MessageLookupByLibrary.simpleMessage(
      "Background settings",
    ),
    "editorBorderSettingsTooltip": MessageLookupByLibrary.simpleMessage(
      "Border settings",
    ),
    "editorCanvasBackgroundSetting": MessageLookupByLibrary.simpleMessage(
      "Canvas background settings",
    ),
    "editorCropTooltip": MessageLookupByLibrary.simpleMessage("Crop"),
    "editorDeleteTooltip": MessageLookupByLibrary.simpleMessage("Delete"),
    "editorDiscardAndLeave": MessageLookupByLibrary.simpleMessage(
      "Discard and go back",
    ),
    "editorDiscardMessage": MessageLookupByLibrary.simpleMessage(
      "Your current collage won\'t be saved after you go back, and you\'ll need to edit it again.",
    ),
    "editorDiscardTitle": MessageLookupByLibrary.simpleMessage(
      "Discard your edits?",
    ),
    "editorKeepEditing": MessageLookupByLibrary.simpleMessage("Keep editing"),
    "editorLayerListTooltip": MessageLookupByLibrary.simpleMessage(
      "Layer list",
    ),
    "editorLayoutSettingsTooltip": MessageLookupByLibrary.simpleMessage(
      "Change layout",
    ),
    "editorOrPickSolidColor": MessageLookupByLibrary.simpleMessage(
      "Or pick a solid color:",
    ),
    "editorPhotoSelectionRequired": MessageLookupByLibrary.simpleMessage(
      "Please select 2 to 12 photos from the home page.",
    ),
    "editorPickBackgroundImage": MessageLookupByLibrary.simpleMessage(
      "Pick base image from album",
    ),
    "editorReselectMessage": MessageLookupByLibrary.simpleMessage(
      "Selecting photos again will clear your current collage layout and edits.",
    ),
    "editorReselectPhotos": MessageLookupByLibrary.simpleMessage(
      "Select again",
    ),
    "editorReselectTitle": MessageLookupByLibrary.simpleMessage(
      "Select photos again?",
    ),
    "editorSaveToAlbumTooltip": MessageLookupByLibrary.simpleMessage(
      "Save to album",
    ),
    "editorTitle": MessageLookupByLibrary.simpleMessage("Edit"),
    "error": MessageLookupByLibrary.simpleMessage("Error"),
    "exportedHistoryCategoryEmpty": MessageLookupByLibrary.simpleMessage(
      "No exports in this category yet",
    ),
    "exportedHistoryDeleteMessage": MessageLookupByLibrary.simpleMessage(
      "This deletes the local edit record. The file already saved in your album will remain untouched.",
    ),
    "exportedHistoryDeleteTitle": MessageLookupByLibrary.simpleMessage(
      "Delete export record?",
    ),
    "exportedHistoryFilterAll": MessageLookupByLibrary.simpleMessage("All"),
    "exportedHistoryTitle": MessageLookupByLibrary.simpleMessage(
      "Exported History",
    ),
    "exportedHistoryTypeCollage": MessageLookupByLibrary.simpleMessage(
      "Collage",
    ),
    "exportedHistoryTypeVideo": MessageLookupByLibrary.simpleMessage("Video"),
    "homeBlankCanvas": MessageLookupByLibrary.simpleMessage("Blank canvas"),
    "homeCreateVideo": MessageLookupByLibrary.simpleMessage("Create video"),
    "homePickPhoto": MessageLookupByLibrary.simpleMessage("Pick photo"),
    "homeSettingsTooltip": MessageLookupByLibrary.simpleMessage("Settings"),
    "homeTagline": MessageLookupByLibrary.simpleMessage(
      "Start selecting photos for collage or clipping",
    ),
    "imageProcessingFailed": MessageLookupByLibrary.simpleMessage(
      "Image processing failed",
    ),
    "imageSavedToAlbum": MessageLookupByLibrary.simpleMessage(
      "Image saved to album",
    ),
    "layerItem": m0,
    "layerListEmpty": MessageLookupByLibrary.simpleMessage("No overlay items"),
    "layerListTitle": MessageLookupByLibrary.simpleMessage(
      "Layer list (drag to reorder)",
    ),
    "layoutMainBottom": MessageLookupByLibrary.simpleMessage("Main bottom"),
    "layoutMainLeft": MessageLookupByLibrary.simpleMessage("Main left"),
    "layoutMainRight": MessageLookupByLibrary.simpleMessage("Main right"),
    "layoutMainTop": MessageLookupByLibrary.simpleMessage("Main top"),
    "layoutSettings": MessageLookupByLibrary.simpleMessage("Choose layout"),
    "layoutTranspose": MessageLookupByLibrary.simpleMessage(
      "Switch grid direction",
    ),
    "ok": MessageLookupByLibrary.simpleMessage("OK"),
    "permissionError": MessageLookupByLibrary.simpleMessage("Permission error"),
    "pickerAdd": MessageLookupByLibrary.simpleMessage("Add"),
    "pickerLoadFailed": MessageLookupByLibrary.simpleMessage(
      "Some photos could not be loaded. Please try again.",
    ),
    "pickerMinimumHint": MessageLookupByLibrary.simpleMessage(
      "Select 2 to 12 photos",
    ),
    "pickerOpenSettings": MessageLookupByLibrary.simpleMessage("Open settings"),
    "pickerTitle": MessageLookupByLibrary.simpleMessage("Select photos"),
    "purchaseFailed": MessageLookupByLibrary.simpleMessage(
      "Purchase failed. Please try again later.",
    ),
    "reset": MessageLookupByLibrary.simpleMessage("Reset"),
    "save": MessageLookupByLibrary.simpleMessage("Save"),
    "saveFailed": m1,
    "settingContactUs": MessageLookupByLibrary.simpleMessage("Contact us"),
    "settingOneTimePurchaseForever": MessageLookupByLibrary.simpleMessage(
      "One-time purchase, remove forever",
    ),
    "settingPrivacyPolicyAndTerms": MessageLookupByLibrary.simpleMessage(
      "Privacy Policy & Terms",
    ),
    "settingRemoveAds": MessageLookupByLibrary.simpleMessage("Remove ads"),
    "settingSectionAbout": MessageLookupByLibrary.simpleMessage("About"),
    "settingSectionPurchase": MessageLookupByLibrary.simpleMessage("Purchase"),
    "settingTitle": MessageLookupByLibrary.simpleMessage("Settings"),
    "settingUnlocked": MessageLookupByLibrary.simpleMessage("Unlocked"),
    "settingVersion": MessageLookupByLibrary.simpleMessage("Version"),
    "shapeCircle": MessageLookupByLibrary.simpleMessage("Circle"),
    "shapeHeart": MessageLookupByLibrary.simpleMessage("Heart"),
    "shapeRectangle": MessageLookupByLibrary.simpleMessage("Rectangle"),
    "shapeRoundedRectangle": MessageLookupByLibrary.simpleMessage("Rounded"),
    "shapeStar": MessageLookupByLibrary.simpleMessage("Star"),
    "subscriptionActive": MessageLookupByLibrary.simpleMessage(
      "Ad-free subscription is active",
    ),
    "subscriptionAndroidOnly": MessageLookupByLibrary.simpleMessage(
      "Subscriptions are not supported on this device.",
    ),
    "subscriptionBenefitNoAds": MessageLookupByLibrary.simpleMessage(
      "Remove all ads",
    ),
    "subscriptionBenefitUninterrupted": MessageLookupByLibrary.simpleMessage(
      "Use every collage feature without interruptions",
    ),
    "subscriptionButton": MessageLookupByLibrary.simpleMessage("Subscribe now"),
    "subscriptionDescription": MessageLookupByLibrary.simpleMessage(
      "Your subscription is our greatest support, motivating us to continuously improve PicGrids and bring you a better creative experience.",
    ),
    "subscriptionEntrySubtitle": MessageLookupByLibrary.simpleMessage(
      "Subscribe to remove all ads",
    ),
    "subscriptionHeadline": MessageLookupByLibrary.simpleMessage(
      "Enjoy PicGrid without ads",
    ),
    "subscriptionPerMonth": MessageLookupByLibrary.simpleMessage("/ month"),
    "subscriptionPlanPreparing": MessageLookupByLibrary.simpleMessage(
      "Subscription plan coming soon",
    ),
    "subscriptionProductUnavailable": MessageLookupByLibrary.simpleMessage(
      "The subscription was not found. Confirm that it is available in the store and that the test account is eligible to purchase it.",
    ),
    "subscriptionPurchaseCanceled": MessageLookupByLibrary.simpleMessage(
      "Purchase canceled.",
    ),
    "subscriptionPurchasePending": MessageLookupByLibrary.simpleMessage(
      "Your transaction is being processed…",
    ),
    "subscriptionPurchaseSuccess": MessageLookupByLibrary.simpleMessage(
      "Subscription successful. Ads have been removed.",
    ),
    "subscriptionRenewalNotice": MessageLookupByLibrary.simpleMessage(
      "The subscription period is 1 month. The store will display the final price and billing period. Auto-renewing subscriptions can be canceled in your store account settings.",
    ),
    "subscriptionRestore": MessageLookupByLibrary.simpleMessage(
      "Restore purchases",
    ),
    "subscriptionRestoreFailed": MessageLookupByLibrary.simpleMessage(
      "Purchases could not be restored. Please try again later.",
    ),
    "subscriptionRestoreFinished": MessageLookupByLibrary.simpleMessage(
      "Purchase restoration check completed.",
    ),
    "subscriptionRestoring": MessageLookupByLibrary.simpleMessage(
      "Restoring purchases…",
    ),
    "subscriptionStoreUnavailable": MessageLookupByLibrary.simpleMessage(
      "The store is currently unavailable.",
    ),
    "subscriptionTitle": MessageLookupByLibrary.simpleMessage(
      "Ad-free subscription",
    ),
    "success": MessageLookupByLibrary.simpleMessage("Success"),
    "videoAnimBottomToTop": MessageLookupByLibrary.simpleMessage(
      "Fly Bottom → Top",
    ),
    "videoAnimLeftToRight": MessageLookupByLibrary.simpleMessage(
      "Fly Left → Right",
    ),
    "videoAnimNone": MessageLookupByLibrary.simpleMessage("None"),
    "videoAnimRightToLeft": MessageLookupByLibrary.simpleMessage(
      "Fly Right → Left",
    ),
    "videoAnimTopToBottom": MessageLookupByLibrary.simpleMessage(
      "Fly Top → Bottom",
    ),
    "videoAnimZoomIn": MessageLookupByLibrary.simpleMessage("Zoom In"),
    "videoAnimZoomOut": MessageLookupByLibrary.simpleMessage("Zoom Out"),
    "videoChangeMusic": MessageLookupByLibrary.simpleMessage("Change"),
    "videoClipAnimationLabel": MessageLookupByLibrary.simpleMessage(
      "Animation",
    ),
    "videoClipDurationLabel": MessageLookupByLibrary.simpleMessage("Duration"),
    "videoClipDurationSeconds": m2,
    "videoClipIndexTitle": m3,
    "videoClipSpeedLabel": MessageLookupByLibrary.simpleMessage(
      "Animation speed",
    ),
    "videoDiscardMessage": MessageLookupByLibrary.simpleMessage(
      "Your current timeline and animations will not be kept.",
    ),
    "videoDiscardTitle": MessageLookupByLibrary.simpleMessage(
      "Discard current video?",
    ),
    "videoEditClipButton": MessageLookupByLibrary.simpleMessage("Edit clip"),
    "videoEditorTitle": MessageLookupByLibrary.simpleMessage("Photo Animation"),
    "videoExportFailed": m4,
    "videoExportProgress": m5,
    "videoExportTooltip": MessageLookupByLibrary.simpleMessage("Export video"),
    "videoExporting": MessageLookupByLibrary.simpleMessage(
      "Exporting video...",
    ),
    "videoHistoryDeleteMessage": MessageLookupByLibrary.simpleMessage(
      "This deletes the local edit record. The video already saved in your album will remain untouched.",
    ),
    "videoHistoryDeleteTitle": MessageLookupByLibrary.simpleMessage(
      "Delete video record?",
    ),
    "videoHistoryPhotoCount": m6,
    "videoHistoryTitle": MessageLookupByLibrary.simpleMessage(
      "Exported Videos",
    ),
    "videoImportMusic": MessageLookupByLibrary.simpleMessage("Import music"),
    "videoMusicDrmProtected": MessageLookupByLibrary.simpleMessage(
      "This song is DRM-protected (e.g. Apple Music streaming) and cannot be exported into a video.",
    ),
    "videoMusicFromFiles": MessageLookupByLibrary.simpleMessage(
      "Choose from Files",
    ),
    "videoMusicFromFilesSubtitle": MessageLookupByLibrary.simpleMessage(
      "Supports MP3, M4A, WAV, and other audio files",
    ),
    "videoMusicFromLibrary": MessageLookupByLibrary.simpleMessage(
      "Choose from Music library",
    ),
    "videoMusicFromLibrarySubtitle": MessageLookupByLibrary.simpleMessage(
      "Pick local non-DRM songs saved on this device",
    ),
    "videoMusicFromVideo": MessageLookupByLibrary.simpleMessage(
      "Extract audio from video",
    ),
    "videoMusicFromVideoSubtitle": MessageLookupByLibrary.simpleMessage(
      "Pick a video from your library and use its audio track",
    ),
    "videoMusicImporting": MessageLookupByLibrary.simpleMessage(
      "Processing audio...",
    ),
    "videoMusicLoadFailed": MessageLookupByLibrary.simpleMessage(
      "Unable to load this audio file. Please pick an MP3, M4A, or WAV file.",
    ),
    "videoMusicNoAudioTrack": MessageLookupByLibrary.simpleMessage(
      "The selected video does not contain an audio track.",
    ),
    "videoMusicSourceTitle": MessageLookupByLibrary.simpleMessage(
      "Choose music source",
    ),
    "videoMusicTooltip": MessageLookupByLibrary.simpleMessage(
      "Background music",
    ),
    "videoRandomizeTooltip": MessageLookupByLibrary.simpleMessage(
      "Randomize animations",
    ),
    "videoRemoveMusic": MessageLookupByLibrary.simpleMessage("Remove music"),
    "videoReselectMessage": MessageLookupByLibrary.simpleMessage(
      "Selecting photos again will reset the current timeline and animations.",
    ),
    "videoReselectTitle": MessageLookupByLibrary.simpleMessage(
      "Select photos again?",
    ),
    "videoSavedToAlbum": MessageLookupByLibrary.simpleMessage(
      "Video saved to album",
    ),
    "videoSpeedFast": MessageLookupByLibrary.simpleMessage("Fast"),
    "videoSpeedNormal": MessageLookupByLibrary.simpleMessage("Normal"),
    "videoSpeedSlow": MessageLookupByLibrary.simpleMessage("Slow"),
    "videoTimelineEditHint": MessageLookupByLibrary.simpleMessage(
      "Tap the active photo again to customize animation & duration",
    ),
    "videoTimelineTitle": MessageLookupByLibrary.simpleMessage("Timeline"),
  };
}
