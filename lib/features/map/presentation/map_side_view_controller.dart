import 'package:flutter/cupertino.dart';
import 'package:sportm8s/features/map/domain/map_enums.dart';
import 'package:sportm8s/features/map/presentation/map_view_initializer.dart';

class MapSideViewController extends ChangeNotifier{
  MapScreenType _mapScreenType = MapScreenType.Invalid;
  MapViewDataContainer mapViewDataContainer = MapViewDataContainer.returnDummy();

  MapScreenType get mapScreenType => _mapScreenType;

  void setMapScreenType(MapScreenType mapScreenType){
    _mapScreenType = mapScreenType;
    notifyListeners();
  }

}