import 'package:flutter/material.dart';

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