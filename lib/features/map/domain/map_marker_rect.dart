import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:sportm8s/features/map/presentation/markers/map_icon.dart';

class MapMarkerRect{
  String iconID;
  Rect rect;
  MapIcon mapIcon;

  MapMarkerRect(this.iconID , this.rect , this.mapIcon);
}