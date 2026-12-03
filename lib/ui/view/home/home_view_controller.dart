import 'package:get/get.dart';
import 'package:pic_grid/model/grid_collage_project.dart';
import 'package:pic_grid/model/photo_video_project.dart';
import 'package:pic_grid/routes/routes.dart';
import 'package:pic_grid/services/grid_collage_project_service.dart';
import 'package:pic_grid/services/photo_video_project_service.dart';
import 'package:pic_grid/ui/weiget/mixins/loading_mixin.dart';
import 'package:pic_grid/ui/view/photo_picker/photo_picker_view.dart';

enum ExportedHistoryFilter { all, collage, video }

class HomeViewController extends GetxController with LoadingMixin {
  // final languageService = Get.find<LanguageService>();
  var message = ''.obs;
  final historyFilter = ExportedHistoryFilter.all.obs;

  void setHistoryFilter(ExportedHistoryFilter filter) {
    historyFilter.value = filter;
  }

  void checkFirstAndLogin() async {}

  Future<void> pickImages() async {
    final context = Get.context;
    if (context == null) return;
    final images = await PhotoPickerView.pick(context);

    if (images.isEmpty) return;

    await Get.toNamed(Routes.gridCollageView, arguments: images);
  }

  Future<void> pickVideoImages() async {
    final context = Get.context;
    if (context == null) return;
    final images = await PhotoPickerView.pick(context);

    if (images.isEmpty) return;

    await Get.toNamed(Routes.photoVideoView, arguments: images);
  }

  Future<void> openCollageProject(GridCollageProject project) async {
    await Get.toNamed(Routes.gridCollageView, arguments: project);
  }

  Future<void> deleteCollageProject(GridCollageProject project) async {
    await GridCollageProjectService.instance.deleteProject(project.id);
  }

  Future<void> openVideoProject(PhotoVideoProject project) async {
    await Get.toNamed(Routes.photoVideoView, arguments: project);
  }

  Future<void> deleteVideoProject(PhotoVideoProject project) async {
    await PhotoVideoProjectService.instance.deleteProject(project.id);
  }

  @override
  void onInit() async {
    super.onInit();
    // CacheImageManager.initialize(days: 7);
    await executeWithLoading(() async {
      await Future.wait([
        GridCollageProjectService.instance.loadProjects(),
        PhotoVideoProjectService.instance.loadProjects(),
      ]);
      // await languageService.init();
      await Future.delayed(const Duration(milliseconds: 300));
      // if (code != null){
      //   if (code == ErrorConstants.errAppVersionOutdated) {
      //     //版本更新
      //   }else if (await TokenManager.instance.getToken() == null) {
      //     // Get.offAllNamed(Routes.loginView);
      //   }else{
      //     await userController.getUserAndNavigate();
      //   }
      // }else{
      //   if (systemConfigController.responseData == null) {
      //     Get.offAllNamed(Routes.errorView);
      //   }
      // }
    });
  }
}
