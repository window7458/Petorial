// 플랫폼에 맞는 3D 스테이지 뷰를 고름.
export 'dog_stage_controller.dart';
export 'dog_stage_view_mobile.dart'
    if (dart.library.js_interop) 'dog_stage_view_web.dart';
