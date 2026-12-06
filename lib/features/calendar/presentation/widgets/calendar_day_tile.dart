import 'package:flutter/material.dart';
import 'package:sportm8s/features/calendar/domain/calendar_static_values.dart';
import 'package:sportm8s/core/time/calendar_week_day.dart';
import 'package:sportm8s/features/calendar/domain/calendar_enums.dart';
import 'package:sportm8s/core/time/time_utility.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';

class CalendarDayTile extends StatefulWidget{
  final CalendarWeekDay weekDay;
  final int monthDayID;
  final bool hasEventsThisDay;
  final bool isSelected;
  final DateTime dateTime;
  final CalendarWeekButtonType weekButtonType;

  final Function(CalendarDayTile) dateTimeSelectedFunction;


  const CalendarDayTile({super.key , required this.weekDay , required this.monthDayID , required this.hasEventsThisDay ,required this.dateTimeSelectedFunction ,
  required this.isSelected , required this.dateTime , required this.weekButtonType});

  //CalendarDayTile({super.key ,required this.weekDay , required this.monthID});

  @override
  State<StatefulWidget> createState() => _CalendarDayTile();
}

class _CalendarDayTile extends State<CalendarDayTile>{

  @override
  Widget build(BuildContext context) {
    return Material(
      color: widget.isSelected ? SportM8sColors.accent : SportM8sColors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTileTapped,
        child: Column(
          children: [
            SizedBox(height: 6,),
            if(widget.weekButtonType == CalendarWeekButtonType.All)...{
              Text(
                " All ",
                style: Theme
                    .of(context)
                    .textTheme
                    .labelLarge,),
              SizedBox(height: 4, width: 40,),
              Icon(Icons.apps),
              SizedBox(height: 4,),
            }
            else...{
              Text(TimeUtility.weekDayShortcut(widget.weekDay, context),
                style: Theme
                    .of(context)
                    .textTheme
                    .labelMedium,),
              SizedBox(height: 4,),
              Text(widget.monthDayID.toString(), style: Theme
                  .of(context)
                  .textTheme
                  .labelLarge,),
              SizedBox(height: 4,),
              if(widget.hasEventsThisDay)...{
                Icon(Icons.circle,
                  size: CalendarStaticValues.simpleCircleSizeMedium,),
                SizedBox(height: 4,),
              }
            }
          ],
        ),
      ),
    );
  }

  void onTileTapped(){
    widget.dateTimeSelectedFunction(widget);
  }
}