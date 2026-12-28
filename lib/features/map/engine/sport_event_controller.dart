import 'package:flutter/widgets.dart';

class SportEventController extends ChangeNotifier
{
  void onSportEventChanged(){
    notifyListeners();
  }
}