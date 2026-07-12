
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:sportm8s/core/extensions/string_extensions.dart';
import 'package:sportm8s/events/map_event_widget_container.dart';
import 'package:sportm8s/graphics/sportm8s_themes.dart';

class MapCreateEventDatePicker extends StatefulWidget{
  final Function(DateTime) dateTimeSelectedFunction;
  final DateTime? defaultEventDate;
  final Function(TimeOfDay) timeOfDaySelectedFunction;
  final TimeOfDay? defaultEventTime;

  const MapCreateEventDatePicker(this.dateTimeSelectedFunction, this.defaultEventDate , this.timeOfDaySelectedFunction, this.defaultEventTime, {super.key});

  @override
  State<StatefulWidget> createState() => _MapCreateEventDatePicker();
}

class _MapCreateEventDatePicker extends State<MapCreateEventDatePicker>{

  DateTime? selectedEventDate;
  TimeOfDay? selectedEventTime;
  
  @override
  Widget build(BuildContext context) {
    if(widget.defaultEventDate != null && selectedEventDate == null){
      selectedEventDate = widget.defaultEventDate;
    }

    if(widget.defaultEventTime != null && selectedEventTime == null){
      selectedEventTime = widget.defaultEventTime;
    }

    return MapEventWidgetContainer(
      child: Column(
        children: [
          Container(
              child: Text(
                selectedEventDate != null ? selectedEventDate!.toDate() : "" ,

                /*
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                ),

                 */
              )
          ),
          ElevatedButton(
              onPressed: _showDatePicker,
              child: Text("Select Date")
          ),
          if(selectedEventDate != null)...
          [
              Text(
                selectedEventTime != null ? selectedEventTime!.to24h() : "",
                /*
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                ),

                 */
              ),
              ElevatedButton(
                onPressed: _showTimePicker,
                child: Text("Select Time")
              )
          ],
        ]
      ),
    );
  }

  void _showDatePicker() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
      builder: (context , child){
        return SportM8sTheme.datePickerTheme(child, context);
      }
    );


    if(date != null) {
      setState(() {
        selectedEventDate = date;
        widget.dateTimeSelectedFunction(selectedEventDate!);
      });
    }
  }

  void _showTimePicker() async {
    final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
        builder: (context, child) {
          return SportM8sTheme.timePickerTheme(child, context);
        }
    );

    if(time != null) {
      setState(() {
        selectedEventTime = time;
        widget.timeOfDaySelectedFunction(selectedEventTime!);
      });
    }
  }

}