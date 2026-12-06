import 'package:flutter/cupertino.dart';

import 'package:sportm8s/features/map/domain/map_enums.dart';

class MapViewBottomPanelController extends ChangeNotifier{
  MapViewBottomPanelType bottomPanelType = MapViewBottomPanelType.CreatingEvent;

  void changeBottomPanelType(MapViewBottomPanelType type)
  {
    if(type != bottomPanelType) {
      bottomPanelType = type;
      notifyListeners();
    }
  }

}