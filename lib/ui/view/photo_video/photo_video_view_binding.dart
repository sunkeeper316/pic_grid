import 'package:get/get.dart';
import 'package:pic_grid/ui/view/photo_video/photo_video_view_controller.dart';

class PhotoVideoViewBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PhotoVideoViewController>(() => PhotoVideoViewController());
  }
}
