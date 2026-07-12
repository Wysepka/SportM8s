import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/map/models/map_event_data.dart';
import 'package:sportm8s/services/server_sport_service.dart';

class MapEventUpdateButton extends StatelessWidget{
  final VoidCallback onUpdateButtonClicked;

  const MapEventUpdateButton(this.onUpdateButtonClicked, {super.key});

  @override
  Widget build(BuildContext context) {

    return ElevatedButton.icon(
      onPressed: updateMapEventDataButtonClicked,
      label: Text("Update Event"),
      icon: Icon(Icons.cloud_upload),
    );
  }

  void updateMapEventDataButtonClicked(){
    onUpdateButtonClicked();
  }
}