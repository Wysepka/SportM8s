import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class MapEventDeleteButton extends StatelessWidget{
  final void Function() onDeleteButtonCallback;

  const MapEventDeleteButton(this.onDeleteButtonCallback);

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red,   // button background
        foregroundColor: Colors.white,  // text + icon color
      ),
      onPressed: () => showDeleteEventConfirmation(context),
      label: Text("Delete Event"),
      icon: Icon(Icons.cloud_upload),
    );
  }

  Future<bool?> showDeleteEventConfirmation(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete event'),
          content: const Text('Are you sure you want to delete this event?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(true);
                onDeleteButtonCallback();
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

}